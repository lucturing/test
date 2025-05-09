# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.0].define(version: 2025_05_08_181840) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_stat_statements"
  enable_extension "pgcrypto"
  enable_extension "plpgsql"
  enable_extension "uuid-ossp"

  create_table "accessible_counterparties", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "counterparty_id", null: false
    t.integer "added_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "counterparty_id"], name: "index_accessible_counterparties_on_user_id_and_counterparty_id", unique: true
  end

  create_table "account_applications", force: :cascade do |t|
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "deprecated_user_ids", array: true
    t.string "tp_id"
    t.integer "account_id"
    t.string "product", null: false
    t.boolean "demo", default: false, null: false
    t.datetime "archived_at", precision: nil
    t.integer "archiver_id"
    t.string "idempotency_key", null: false
    t.string "bank_client", default: "miser", null: false
    t.text "deprecated_person_application_ids", default: [], null: false, array: true
    t.integer "team_id"
    t.boolean "skip_notifications", default: false
    t.boolean "automatically_issue_cards", default: false, null: false
    t.datetime "cx_notified_at", precision: nil
    t.string "original_status"
    t.datetime "final_decisioned_at", precision: nil
    t.datetime "manual_review_mailers_sent_at", precision: nil
    t.date "send_manual_review_reminders_on"
    t.string "account_type", default: "joint", null: false
    t.string "kyc_model", default: "tp_alloy", null: false
    t.string "application_type", default: "standard", null: false
    t.string "new_team_name"
    t.integer "new_household_id"
    t.index ["account_id"], name: "index_account_applications_on_account_id"
    t.index ["archived_at"], name: "index_account_applications_on_archived_at"
    t.index ["demo"], name: "index_account_applications_on_demo"
    t.index ["deprecated_person_application_ids"], name: "index_account_applications_on_deprecated_person_application_ids", using: :gin
    t.index ["deprecated_user_ids"], name: "index_account_applications_on_deprecated_user_ids", using: :gin
    t.index ["idempotency_key"], name: "index_account_applications_on_idempotency_key", unique: true
    t.index ["original_status"], name: "index_account_applications_on_original_status"
    t.index ["product"], name: "index_account_applications_on_product"
    t.index ["send_manual_review_reminders_on"], name: "index_account_applications_on_send_manual_review_reminders_on"
    t.index ["status"], name: "index_account_applications_on_status"
  end

  create_table "account_ownerships", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "tp_owner_id"
    t.string "role", default: "owner"
    t.string "astra_id"
    t.integer "tx_risk_last_20"
    t.integer "tx_risk_last_10"
    t.integer "tx_risk_last_5"
    t.integer "tx_risk_last_1"
    t.index ["astra_id"], name: "index_account_ownerships_on_astra_id"
    t.index ["tp_owner_id"], name: "index_account_ownerships_on_tp_owner_id"
    t.index ["user_id", "account_id"], name: "index_account_ownerships_on_user_id_and_account_id", unique: true
  end

  create_table "account_person_applications", force: :cascade do |t|
    t.integer "person_application_id", null: false
    t.integer "account_application_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_application_id", "person_application_id"], name: "unique_person_for_application", unique: true
    t.index ["account_application_id"], name: "index_account_person_applications_on_account_application_id"
    t.index ["person_application_id"], name: "index_account_person_applications_on_person_application_id"
  end

  create_table "account_teams", force: :cascade do |t|
    t.string "access_level", default: "owner", null: false
    t.bigint "account_id"
    t.bigint "team_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.index ["account_id", "team_id"], name: "index_account_teams_on_account_id_and_team_id", unique: true
    t.index ["account_id"], name: "index_account_teams_on_account_id"
    t.index ["team_id"], name: "index_account_teams_on_team_id"
  end

  create_table "accounts", force: :cascade do |t|
    t.string "tp_id", null: false
    t.string "status", null: false
    t.integer "account_application_id", null: false
    t.integer "last_available_balance", default: 0, null: false
    t.datetime "first_transaction_at", precision: nil
    t.datetime "initially_funded_at", precision: nil
    t.integer "mask"
    t.string "name"
    t.boolean "tp_locked"
    t.boolean "tp_funded"
    t.string "tp_type"
    t.datetime "last_updated_at", precision: nil
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "bill_reserve_target_in_cents", default: 0, null: false
    t.integer "last_current_balance", default: 0, null: false
    t.datetime "last_balance_updates_at", precision: nil
    t.datetime "first_debited_at", precision: nil
    t.datetime "last_transaction_posted_at", precision: nil
    t.boolean "demo", default: false, null: false
    t.datetime "cards_issued_at", precision: nil
    t.datetime "close_requested_at", precision: nil
    t.integer "close_requester_id"
    t.string "close_requester_type"
    t.datetime "closed_at", precision: nil
    t.integer "closer_id"
    t.string "closer_type"
    t.string "closure_reason"
    t.date "possible_close_date"
    t.integer "bill_reserve_window_days", default: 31, null: false
    t.boolean "closed_for_fraud", default: false, null: false
    t.datetime "first_ach_deposit_processed_at", precision: nil
    t.datetime "first_ach_deposit_posted_at", precision: nil
    t.datetime "first_ach_deposit_available_at", precision: nil
    t.string "bank_client", default: "miser", null: false
    t.string "product_code", default: "personal_checking", null: false
    t.datetime "virtual_cards_issued_at", precision: nil
    t.string "nickname", default: "Available to Spend", null: false
    t.integer "bank_id"
    t.string "category", default: "checking", null: false
    t.datetime "environment_setup_at", precision: nil
    t.integer "funding_transfer_id"
    t.boolean "funding_transfer_completed", default: false
    t.string "risk_score", default: "standard", null: false
    t.boolean "risk_score_admin_override", default: false, null: false
    t.text "deprecated_enabled_bank_features", default: [], null: false, array: true
    t.datetime "zeta_locked_at", precision: nil
    t.string "lock_type"
    t.datetime "first_direct_deposit_at", precision: nil
    t.datetime "first_transfer_scheduled_at", precision: nil
    t.string "closure_initiated_by"
    t.text "lock_reason"
    t.boolean "pause_source_updates", default: false
    t.string "account_number_archive"
    t.string "routing_number_archive"
    t.integer "consecutive_overdraft_days", default: 0, null: false
    t.datetime "qualified_for_referral_full_conversion_at", precision: nil
    t.string "closure_workflow", default: "standard"
    t.decimal "default_interest_rate", precision: 5, scale: 5, default: "0.0", null: false
    t.datetime "ach_trusted_at", precision: nil
    t.string "tier"
    t.string "account_type", default: "joint", null: false
    t.jsonb "notification_meta", default: {}, null: false
    t.boolean "interest_eligible", default: true, null: false
    t.datetime "interest_disabled_at", precision: nil
    t.integer "deprecated_household_id"
    t.integer "consecutive_zero_balance_days", default: 0, null: false
    t.boolean "forex_exempt", default: false, null: false
    t.integer "rolling_avg_available_amount_in_cents"
    t.boolean "zeta_pay_eligible", default: false, null: false
    t.boolean "has_had_bill", default: false
    t.boolean "has_had_goal", default: false
    t.boolean "has_had_transfer", default: false
    t.integer "current_balance_in_cents_at_close"
    t.string "original_account_type"
    t.datetime "account_type_updated_at"
    t.datetime "sunset_at"
    t.string "sunset_method"
    t.index ["account_application_id"], name: "index_accounts_on_account_application_id"
    t.index ["bank_id"], name: "index_accounts_on_bank_id"
    t.index ["cards_issued_at"], name: "index_accounts_on_cards_issued_at"
    t.index ["close_requested_at"], name: "index_accounts_on_close_requested_at"
    t.index ["closed_at"], name: "index_accounts_on_closed_at"
    t.index ["closed_for_fraud"], name: "index_accounts_on_closed_for_fraud"
    t.index ["consecutive_overdraft_days"], name: "index_accounts_on_consecutive_overdraft_days"
    t.index ["demo"], name: "index_accounts_on_demo"
    t.index ["deprecated_household_id"], name: "index_accounts_on_deprecated_household_id"
    t.index ["first_debited_at"], name: "index_accounts_on_first_debited_at"
    t.index ["first_transaction_at"], name: "index_accounts_on_first_transaction_at"
    t.index ["last_updated_at"], name: "index_accounts_on_last_updated_at"
    t.index ["lock_type"], name: "index_accounts_on_lock_type"
    t.index ["risk_score"], name: "index_accounts_on_risk_score"
    t.index ["tier"], name: "index_accounts_on_tier"
    t.index ["tp_id"], name: "index_accounts_on_tp_id", unique: true
    t.index ["zeta_locked_at"], name: "index_accounts_on_zeta_locked_at"
  end

  create_table "activity_events", force: :cascade do |t|
    t.string "event", null: false
    t.integer "user_id"
    t.jsonb "meta", default: {}, null: false
    t.datetime "processed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event"], name: "index_activity_events_on_event"
    t.index ["processed_at"], name: "index_activity_events_on_processed_at"
    t.index ["user_id"], name: "index_activity_events_on_user_id"
  end

  create_table "admin_logs", force: :cascade do |t|
    t.integer "admin_id"
    t.string "browser"
    t.string "ip_address"
    t.string "action"
    t.jsonb "params"
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "conversation_id"
    t.index ["admin_id"], name: "index_admin_logs_on_admin_id"
  end

  create_table "admin_notes", force: :cascade do |t|
    t.integer "creator_id", null: false
    t.string "creator_type", null: false
    t.integer "source_id", null: false
    t.string "source_type", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id", "creator_type"], name: "index_admin_notes_on_creator_id_and_creator_type"
    t.index ["source_id", "source_type"], name: "index_admin_notes_on_source_id_and_source_type"
  end

  create_table "admins", force: :cascade do |t|
    t.string "first_name"
    t.string "last_name"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "remember_created_at", precision: nil
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at", precision: nil
    t.datetime "last_sign_in_at", precision: nil
    t.inet "current_sign_in_ip"
    t.inet "last_sign_in_ip"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "creator_id"
    t.string "time_zone"
    t.string "reset_password_token"
    t.string "reset_password_sent_at"
    t.text "roles", default: [], array: true
    t.index ["email"], name: "index_admins_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admins_on_reset_password_token"
    t.index ["unlock_token"], name: "index_admins_on_unlock_token", unique: true
  end

  create_table "affiliates", force: :cascade do |t|
    t.string "name", null: false
    t.string "default_slug"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "alerts", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "title", null: false
    t.string "event", null: false
    t.integer "source_id"
    t.string "source_type"
    t.datetime "dismissed_at", precision: nil
    t.datetime "actioned_at", precision: nil
    t.datetime "expires_at", precision: nil
    t.datetime "expired_at", precision: nil
    t.jsonb "meta", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "subtitle"
    t.string "context", default: "informative"
    t.datetime "deleted_at", precision: nil
    t.datetime "read_at", precision: nil
    t.integer "team_id"
    t.index ["actioned_at"], name: "index_alerts_on_actioned_at"
    t.index ["dismissed_at"], name: "index_alerts_on_dismissed_at"
    t.index ["event"], name: "index_alerts_on_event"
    t.index ["expired_at"], name: "index_alerts_on_expired_at"
    t.index ["expires_at"], name: "index_alerts_on_expires_at"
    t.index ["source_id", "source_type"], name: "index_alerts_on_source_id_and_source_type"
    t.index ["user_id", "team_id"], name: "index_alerts_on_user_id_and_team_id"
    t.index ["user_id"], name: "index_alerts_on_user_id"
  end

  create_table "analytics_events", force: :cascade do |t|
    t.string "name", null: false
    t.jsonb "data", default: {}, null: false
    t.datetime "processed_at", precision: nil
    t.string "source"
    t.string "target", default: "system", null: false
    t.integer "reportable_identity_id"
    t.string "ip_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.string "duuid"
    t.index ["reportable_identity_id"], name: "index_analytics_events_on_reportable_identity_id"
    t.index ["user_id"], name: "index_analytics_events_on_user_id"
  end

  create_table "analytics_profiles", force: :cascade do |t|
    t.string "external_id", null: false
    t.integer "user_id", null: false
    t.datetime "last_synced_at", precision: nil
    t.string "sync_target", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "signup_flow"
    t.string "signup_modality"
    t.datetime "invited_partner_at", precision: nil
    t.datetime "claimed_invitation_at", precision: nil
    t.string "branch_3p"
    t.string "branch_channel"
    t.string "branch_feature"
    t.string "branch_campaign"
    t.string "branch_ad_set_id"
    t.string "branch_ad_set_name"
    t.string "branch_campaign_id"
    t.string "branch_publisher_name"
    t.string "branch_ad_account_id"
    t.string "branch_ad_partner_id"
    t.string "branch_ad_partner_name"
    t.string "branch_ad_format"
    t.string "branch_campaign_type"
    t.index ["external_id"], name: "index_analytics_profiles_on_external_id", unique: true
    t.index ["user_id", "sync_target"], name: "index_analytics_profiles_on_user_id_and_sync_target", unique: true
    t.index ["user_id"], name: "index_analytics_profiles_on_user_id"
  end

  create_table "api_client_trackings", force: :cascade do |t|
    t.integer "api_client_id", null: false
    t.integer "source_id", null: false
    t.string "source_type", null: false
    t.datetime "deactivated_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["api_client_id"], name: "index_api_client_trackings_on_api_client_id"
    t.index ["deactivated_at"], name: "index_api_client_trackings_on_deactivated_at"
    t.index ["source_id", "source_type"], name: "index_api_client_trackings_on_source_id_and_source_type"
  end

  create_table "api_clients", force: :cascade do |t|
    t.string "name", null: false
    t.string "client_id", null: false
    t.string "client_secret", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "webhook_url"
    t.index ["client_id", "client_secret"], name: "index_api_clients_on_client_id_and_client_secret"
    t.index ["client_id"], name: "index_api_clients_on_client_id", unique: true
    t.index ["client_secret"], name: "index_api_clients_on_client_secret", unique: true
  end

  create_table "app_metrics", force: :cascade do |t|
    t.string "range", default: "day", null: false
    t.datetime "starts_at", precision: nil, null: false
    t.datetime "ends_at", precision: nil, null: false
    t.jsonb "metrics", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["range", "starts_at", "ends_at"], name: "index_app_metrics_on_range_and_starts_at_and_ends_at"
  end

  create_table "app_review_requests", force: :cascade do |t|
    t.datetime "processed_at", precision: nil
    t.string "processing_errors"
    t.bigint "user_id", null: false
    t.string "modality"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_app_review_requests_on_user_id", unique: true
  end

  create_table "assets", force: :cascade do |t|
    t.string "key"
    t.string "format"
    t.integer "parent_id"
    t.string "parent_type"
    t.integer "creator_id"
    t.string "creator_type"
    t.datetime "deleted_at", precision: nil
    t.integer "deleted_by_id"
    t.string "deleted_by_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "note"
    t.string "cdn_short_url"
  end

  create_table "astra_chargebacks", force: :cascade do |t|
    t.integer "astra_transfer_id", null: false
    t.string "action_status", null: false
    t.string "cb_id", null: false
    t.datetime "astra_created_at"
    t.string "exception_code"
    t.date "exception_date"
    t.string "exception_description"
    t.string "exception_id"
    t.integer "exception_settled_amount_in_cents"
    t.string "exception_type"
    t.string "merchant_reference_id"
    t.string "network_id"
    t.date "original_creation_date"
    t.date "original_processed_date"
    t.integer "original_settled_amount_in_cents"
    t.date "status_date"
    t.datetime "astra_updated_at"
    t.string "astra_user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["astra_transfer_id"], name: "index_astra_chargebacks_on_astra_transfer_id"
    t.index ["cb_id"], name: "index_astra_chargebacks_on_cb_id", unique: true
  end

  create_table "astra_routines", force: :cascade do |t|
    t.string "astra_id", null: false
    t.integer "transfer_id"
    t.string "status", null: false
    t.string "name", null: false
    t.integer "amount_in_cents", null: false
    t.string "source_id", null: false
    t.string "destination_id", null: false
    t.string "destination_user_id"
    t.datetime "start_at"
    t.datetime "astra_created_at"
    t.boolean "active", null: false
    t.string "payment_route"
    t.string "astra_type", null: false
    t.boolean "blocked"
    t.decimal "debit_fee_percent", precision: 15, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["astra_id"], name: "index_astra_routines_on_astra_id", unique: true
    t.index ["destination_id"], name: "index_astra_routines_on_destination_id"
    t.index ["source_id"], name: "index_astra_routines_on_source_id"
    t.index ["transfer_id"], name: "index_astra_routines_on_transfer_id"
  end

  create_table "astra_transfers", force: :cascade do |t|
    t.string "astra_id", null: false
    t.string "routine_type"
    t.string "routine_name"
    t.string "routine_id"
    t.integer "astra_routine_id"
    t.string "client_correlation_id"
    t.string "astra_source_id", null: false
    t.string "astra_destination_id", null: false
    t.string "astra_destination_user_id"
    t.integer "amount_in_cents", null: false
    t.string "payment_type"
    t.datetime "initiated_at"
    t.datetime "astra_updated_at"
    t.datetime "estimated_clearing_date"
    t.string "astra_settlement_reason"
    t.string "failure_reason"
    t.string "status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["astra_id"], name: "index_astra_transfers_on_astra_id", unique: true
    t.index ["astra_routine_id"], name: "index_astra_transfers_on_astra_routine_id"
  end

  create_table "async_client_events", force: :cascade do |t|
    t.integer "user_id", null: false
    t.datetime "processed_at", precision: nil
    t.string "name", null: false
    t.jsonb "data", default: {}, null: false
    t.string "target", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "obj_id"
    t.string "obj_type"
    t.index ["obj_id", "obj_type"], name: "index_async_client_events_on_obj_id_and_obj_type"
    t.index ["user_id", "processed_at"], name: "index_async_client_events_on_user_id_and_processed_at"
  end

  create_table "automation_disbursements", force: :cascade do |t|
    t.string "source_type"
    t.integer "source_id"
    t.string "target_type"
    t.integer "target_id"
    t.integer "amount_in_cents"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "transfer_id"
    t.string "error_message"
    t.string "transfer_context", default: "transfer", null: false
    t.integer "zeta_payee_id"
    t.integer "priority", default: 0
    t.string "fulfillment_status", default: "pending"
    t.integer "realized_amount_in_cents"
    t.index ["priority"], name: "index_automation_disbursements_on_priority"
    t.index ["source_type", "source_id", "target_type", "target_id"], name: "unique_automation_disbursements", unique: true
    t.index ["source_type", "source_id"], name: "index_automation_disbursements_on_source_type_and_source_id"
    t.index ["target_type", "target_id"], name: "index_automation_disbursements_on_target_type_and_target_id"
    t.index ["transfer_id"], name: "index_automation_disbursements_on_transfer_id"
  end

  create_table "automation_instances", force: :cascade do |t|
    t.bigint "automation_id", null: false
    t.bigint "automation_rule_id", null: false
    t.date "process_on", null: false
    t.datetime "processed_at", precision: nil
    t.string "status", default: "pending", null: false
    t.jsonb "deprecated_disbursements", default: []
    t.jsonb "deprecated_results", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "tran_id"
    t.text "matched_nsf_tran_ids", default: [], null: false, array: true
    t.integer "manual_processor_id"
    t.string "manual_processor_type"
    t.string "error_message"
    t.datetime "notifications_sent_at"
    t.boolean "fallback_used", default: false, null: false
    t.integer "fallback_amount_in_cents"
    t.index ["automation_id"], name: "index_automation_instances_on_automation_id"
    t.index ["automation_rule_id", "process_on"], name: "index_automation_instances_on_automation_rule_id_and_process_on", unique: true
    t.index ["automation_rule_id"], name: "index_automation_instances_on_automation_rule_id"
    t.index ["notifications_sent_at"], name: "index_automation_instances_on_notifications_sent_at"
    t.index ["tran_id"], name: "index_automation_instances_on_tran_id"
  end

  create_table "automation_rules", force: :cascade do |t|
    t.bigint "automation_id", null: false
    t.string "automation_cycle", null: false
    t.jsonb "deprecated_disbursements", default: []
    t.datetime "deleted_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "deleter_id"
    t.string "deleter_type"
    t.index ["automation_id"], name: "index_automation_rules_on_automation_id"
  end

  create_table "automations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "owner_id"
    t.bigint "creator_id", null: false
    t.string "name"
    t.date "starts_on"
    t.string "frequency", null: false
    t.integer "day_one", null: false
    t.integer "day_two"
    t.integer "amount_in_cents"
    t.datetime "activated_at", precision: nil
    t.datetime "deleted_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "deleter_id"
    t.string "deleter_type"
    t.integer "recurring_item_stream_id"
    t.string "type", default: "Paycheck", null: false
    t.string "source_type"
    t.bigint "source_id"
    t.string "disbursement_strategy", default: "user_defined", null: false
    t.boolean "deleted_by_feature_disabler", default: false, null: false
    t.jsonb "cached_schedule", default: []
    t.boolean "fallback_to_ats", default: false, null: false
    t.integer "replaced_automation_id"
    t.index ["account_id"], name: "index_automations_on_account_id"
    t.index ["cached_schedule"], name: "index_automations_on_cached_schedule", using: :gin
    t.index ["creator_id"], name: "index_automations_on_creator_id"
    t.index ["deleted_at"], name: "index_automations_on_deleted_at"
    t.index ["owner_id"], name: "index_automations_on_owner_id"
    t.index ["recurring_item_stream_id"], name: "index_automations_on_recurring_item_stream_id"
    t.index ["replaced_automation_id"], name: "index_automations_on_replaced_automation_id"
    t.index ["source_type", "source_id"], name: "index_automations_on_source_type_and_source_id"
    t.index ["type"], name: "index_automations_on_type"
  end

  create_table "balance_snapshots", force: :cascade do |t|
    t.integer "available_balance"
    t.integer "current_balance"
    t.datetime "recorded_at", precision: nil
    t.integer "obj_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "obj_type"
    t.integer "eod_source_balance_in_cents"
    t.integer "savings_balance"
    t.integer "bill_reserve_target_balance"
    t.integer "bill_reserve_balance"
    t.integer "available_to_spend"
    t.index ["obj_id", "recorded_at"], name: "index_balance_snapshots_on_obj_id_and_recorded_at"
    t.index ["obj_type", "obj_id"], name: "index_balance_snapshots_on_obj_type_and_obj_id"
  end

  create_table "bank_features", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "name", null: false
    t.datetime "activated_at", precision: nil
    t.integer "admin_overrider_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "name"], name: "index_bank_features_on_account_id_and_name", unique: true
    t.index ["activated_at"], name: "index_bank_features_on_activated_at"
  end

  create_table "banks", force: :cascade do |t|
    t.string "name"
    t.string "full_name"
    t.string "street_address_1"
    t.string "street_address_2"
    t.string "city"
    t.string "state_abbr"
    t.string "postal_code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "physical_cards", default: false, null: false
    t.boolean "virtual_cards", default: false, null: false
    t.boolean "wires", default: false, null: false
    t.boolean "mrdc", default: false, null: false
    t.string "bank_client"
    t.boolean "billpay_check", default: false, null: false
    t.boolean "billpay_ach", default: false, null: false
    t.integer "standard_day_ach_credit_limit"
    t.integer "standard_day_ach_debit_limit"
    t.integer "standard_day_wire_limit"
    t.integer "standard_day_mrdc_limit"
    t.integer "standard_week_ach_credit_limit"
    t.integer "standard_week_ach_debit_limit"
    t.integer "standard_week_wire_limit"
    t.integer "standard_week_mrdc_limit"
    t.integer "standard_month_ach_credit_limit"
    t.integer "standard_month_ach_debit_limit"
    t.integer "standard_month_wire_limit"
    t.integer "standard_month_mrdc_limit"
    t.integer "standard_day_physical_card_limit"
    t.integer "standard_day_virtual_card_limit"
    t.integer "min_day_ach_credit_limit"
    t.integer "min_day_ach_debit_limit"
    t.integer "min_day_wire_limit"
    t.integer "min_day_mrdc_limit"
    t.integer "min_week_ach_credit_limit"
    t.integer "min_week_ach_debit_limit"
    t.integer "min_week_wire_limit"
    t.integer "min_week_mrdc_limit"
    t.integer "min_month_ach_credit_limit"
    t.integer "min_month_ach_debit_limit"
    t.integer "min_month_wire_limit"
    t.integer "min_month_mrdc_limit"
    t.integer "min_day_physical_card_limit"
    t.integer "min_day_virtual_card_limit"
    t.boolean "generate_statements"
    t.integer "standard_day_check_issue_limit"
    t.integer "standard_week_check_issue_limit"
    t.integer "standard_month_check_issue_limit"
    t.integer "min_day_check_issue_limit"
    t.integer "min_week_check_issue_limit"
    t.integer "min_month_check_issue_limit"
    t.boolean "check_issue"
    t.boolean "active", default: true, null: false
    t.boolean "billpay_auto", default: false
    t.integer "vip_day_physical_card_limit", default: 500000, null: false
    t.integer "vip_day_virtual_card_limit", default: 500000, null: false
    t.integer "min_day_automation_ach_credit_limit"
    t.integer "min_week_automation_ach_credit_limit"
    t.integer "min_month_automation_ach_credit_limit"
    t.integer "standard_day_automation_ach_credit_limit"
    t.integer "standard_week_automation_ach_credit_limit"
    t.integer "standard_month_automation_ach_credit_limit"
    t.integer "min_day_zeta_pay_limit"
    t.integer "min_week_zeta_pay_limit"
    t.integer "min_month_zeta_pay_limit"
    t.integer "standard_day_zeta_pay_limit"
    t.integer "standard_week_zeta_pay_limit"
    t.integer "standard_month_zeta_pay_limit"
    t.integer "min_day_astra_ach_credit_limit", default: 100000, null: false
    t.integer "min_week_astra_ach_credit_limit", default: 100000, null: false
    t.integer "min_month_astra_ach_credit_limit", default: 100000, null: false
    t.integer "standard_day_astra_ach_credit_limit", default: 100000, null: false
    t.integer "standard_week_astra_ach_credit_limit", default: 100000, null: false
    t.integer "standard_month_astra_ach_credit_limit", default: 100000, null: false
    t.boolean "astra", default: false, null: false
    t.integer "min_day_astra_ach_debit_limit", default: 100000, null: false
    t.integer "min_week_astra_ach_debit_limit", default: 100000, null: false
    t.integer "min_month_astra_ach_debit_limit", default: 100000, null: false
    t.integer "standard_day_astra_ach_debit_limit", default: 100000, null: false
    t.integer "standard_week_astra_ach_debit_limit", default: 100000, null: false
    t.integer "standard_month_astra_ach_debit_limit", default: 100000, null: false
    t.integer "min_day_physical_card_atm_withdrawal_limit", default: 50000, null: false
    t.integer "standard_day_physical_card_atm_withdrawal_limit", default: 50000, null: false
    t.integer "vip_day_physical_card_atm_withdrawal_limit", default: 50000, null: false
    t.boolean "astra_deposit", default: false
    t.index ["active"], name: "index_banks_on_active"
    t.index ["bank_client"], name: "index_banks_on_bank_client", unique: true
  end

  create_table "batch_trackers", force: :cascade do |t|
    t.string "batch_type", null: false
    t.date "schedule_date", null: false
    t.datetime "started_at", precision: nil
    t.datetime "completed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "notes"
    t.string "scope"
    t.index ["account_id"], name: "index_batch_trackers_on_account_id"
    t.index ["schedule_date", "scope", "batch_type"], name: "index_batch_trackers_on_schedule_date_and_scope_and_batch_type"
    t.index ["schedule_date"], name: "index_batch_trackers_on_schedule_date"
  end

  create_table "beta_emails", force: :cascade do |t|
    t.string "email", null: false
    t.integer "creator_id", null: false
    t.string "creator_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_beta_emails_on_email"
  end

  create_table "bill_counterparties", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "creator_id", null: false
    t.string "street_address_1"
    t.string "street_address_2"
    t.string "city"
    t.string "state"
    t.string "zipcode"
    t.string "name"
    t.string "tp_id"
    t.datetime "tp_registered_at", precision: nil
    t.integer "deleter_id"
    t.string "deleter_type"
    t.datetime "deleted_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "external_account_id"
    t.string "payment_method", default: "tracked", null: false
    t.string "merchant_code"
    t.string "requested_payment_method"
    t.string "email"
    t.index ["account_id"], name: "index_bill_counterparties_on_account_id"
    t.index ["deleted_at"], name: "index_bill_counterparties_on_deleted_at"
    t.index ["payment_method"], name: "index_bill_counterparties_on_payment_method"
    t.index ["tp_id"], name: "index_bill_counterparties_on_tp_id"
  end

  create_table "bill_infos", force: :cascade do |t|
    t.jsonb "data", default: {}, null: false
    t.integer "relationship_id"
    t.integer "last_editor_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "shared_split_data", default: {}, null: false
    t.integer "account_id", null: false
    t.index ["relationship_id"], name: "index_bill_infos_on_relationship_id", unique: true
  end

  create_table "bill_payments", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "amount_in_cents", null: false
    t.integer "deprecated_bill_counterparty_id"
    t.string "memo"
    t.integer "deprecated_creator_id"
    t.date "deprecated_send_date"
    t.datetime "processed_at", precision: nil
    t.string "deprecated_tp_id"
    t.string "deprecated_tp_error"
    t.string "deprecated_tp_status"
    t.datetime "canceled_at", precision: nil
    t.integer "canceler_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "deprecated_deliver_by_date"
    t.integer "bill_id"
    t.string "bill_idempotency_key"
    t.date "due_date", null: false
    t.date "transaction_appeared_at"
    t.string "canceler_type"
    t.boolean "deprecated_will_deliver", default: true
    t.datetime "deprecated_remediation_expired_at", precision: nil
    t.date "deprecated_original_send_date"
    t.string "context", default: "billpay", null: false
    t.datetime "counterparty_notified_at", precision: nil
    t.integer "deprecated_from_id"
    t.string "deprecated_from_type"
    t.datetime "source_synced_at", precision: nil
    t.boolean "user_edited_amount", default: false
    t.string "status", default: "pending"
    t.boolean "payable", default: false
    t.string "error_message"
    t.datetime "user_skipped_at", precision: nil
    t.bigint "skipped_by_id"
    t.boolean "user_edited_due_date", default: false, null: false
    t.datetime "original_due_date", precision: nil
    t.boolean "user_edited_status", default: false
    t.index ["account_id"], name: "index_bill_payments_on_account_id"
    t.index ["bill_id"], name: "index_bill_payments_on_bill_id"
    t.index ["bill_idempotency_key"], name: "index_bill_payments_on_bill_idempotency_key", unique: true
    t.index ["canceled_at", "status", "transaction_appeared_at", "due_date"], name: "index_bill_payments_on_bills_with_info_fields"
    t.index ["canceled_at"], name: "index_bill_payments_on_canceled_at"
    t.index ["context"], name: "index_bill_payments_on_context"
    t.index ["counterparty_notified_at"], name: "index_bill_payments_on_counterparty_notified_at"
    t.index ["due_date"], name: "index_bill_payments_on_due_date"
    t.index ["original_due_date"], name: "index_bill_payments_on_original_due_date"
    t.index ["payable"], name: "index_bill_payments_on_payable"
    t.index ["skipped_by_id"], name: "index_bill_payments_on_skipped_by_id"
    t.index ["status"], name: "index_bill_payments_on_status"
    t.index ["transaction_appeared_at"], name: "index_bill_payments_on_transaction_appeared_at"
  end

  create_table "bills", force: :cascade do |t|
    t.integer "amount_in_cents", null: false
    t.integer "day_one", null: false
    t.integer "day_two"
    t.datetime "deleted_at", precision: nil
    t.string "frequency", default: "monthly", null: false
    t.integer "month_one"
    t.integer "month_two"
    t.date "starts_on", null: false
    t.integer "deleter_id"
    t.integer "creator_id", null: false
    t.integer "source_id"
    t.string "name", null: false
    t.integer "deprecated_bill_counterparty_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id", null: false
    t.jsonb "split_data", default: {}, null: false
    t.string "source_type"
    t.text "notes"
    t.string "amount_basis"
    t.datetime "autopay_enabled_at", precision: nil
    t.integer "original_bill_id"
    t.boolean "autopay", default: false
    t.bigint "counterparty_id"
    t.string "from_type"
    t.bigint "from_id"
    t.string "reserve_mode", default: "smart", null: false
    t.jsonb "cached_schedule", default: []
    t.string "emoji", default: "🦄", null: false
    t.string "category"
    t.integer "bureau_vendor_id"
    t.index ["account_id"], name: "index_bills_on_account_id"
    t.index ["autopay_enabled_at"], name: "index_bills_on_autopay_enabled_at"
    t.index ["bureau_vendor_id"], name: "index_bills_on_bureau_vendor_id"
    t.index ["cached_schedule"], name: "index_bills_on_cached_schedule", using: :gin
    t.index ["counterparty_id"], name: "index_bills_on_counterparty_id"
    t.index ["deleted_at"], name: "index_bills_on_deleted_at"
    t.index ["from_type", "from_id"], name: "index_bills_on_from"
    t.index ["source_id"], name: "index_bills_on_source_id"
    t.index ["source_type", "source_id"], name: "index_bills_on_source_type_and_source_id"
  end

  create_table "canary_ignores", force: :cascade do |t|
    t.integer "reviewer_id", null: false
    t.string "reviewer_type", null: false
    t.string "object_type", null: false
    t.integer "object_id", null: false
    t.string "reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["object_type", "object_id"], name: "index_canary_ignores_on_object_type_and_object_id"
    t.index ["reviewer_id", "reviewer_type"], name: "index_canary_ignores_on_reviewer_id_and_reviewer_type"
  end

  create_table "card_events", force: :cascade do |t|
    t.integer "merchant_id"
    t.string "external_id", null: false
    t.string "trace_id"
    t.string "external_card_id", null: false
    t.bigint "card_id", null: false
    t.integer "amount_in_cents", null: false
    t.string "message_type", null: false
    t.string "currency"
    t.string "status", null: false
    t.string "network"
    t.string "processor"
    t.string "external_bank_id"
    t.string "external_org_id"
    t.datetime "external_created_at", precision: nil
    t.datetime "external_updated_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "atm_network"
    t.integer "atm_network_fee_in_cents"
    t.bigint "tran_event_id"
    t.bigint "tran_id"
    t.string "decline_reason"
    t.datetime "network_created_at", precision: nil
    t.string "clean_name"
    t.datetime "owner_notified_at", precision: nil
    t.datetime "enriched_at", precision: nil
    t.string "eligible_fee_type", default: "none", null: false
    t.boolean "skip_fees", default: false, null: false
    t.boolean "pin_present"
    t.string "pan_entry_mode"
    t.boolean "foreign_transaction", default: false, null: false
    t.string "token_reference_id"
    t.string "token_requestor_name"
    t.string "token_requestor_id"
    t.index ["card_id"], name: "index_card_events_on_card_id"
    t.index ["eligible_fee_type"], name: "index_card_events_on_eligible_fee_type"
    t.index ["external_id"], name: "index_card_events_on_external_id", unique: true
    t.index ["merchant_id"], name: "index_card_events_on_merchant_id"
    t.index ["token_reference_id"], name: "index_card_events_on_token_reference_id"
    t.index ["trace_id"], name: "index_card_events_on_trace_id"
    t.index ["tran_event_id"], name: "index_card_events_on_tran_event_id"
    t.index ["tran_id"], name: "index_card_events_on_tran_id"
  end

  create_table "card_issue_records", force: :cascade do |t|
    t.integer "account_id"
    t.integer "user_id"
    t.string "idempotency_key"
    t.datetime "processed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "card_product_id"
    t.boolean "skip_notifications", default: false
    t.datetime "disable_processing_set_at", precision: nil
    t.integer "card_id"
    t.integer "replaces_card_id"
    t.string "fee_code"
    t.string "fee_override_reason"
    t.datetime "notifications_sent_at"
    t.string "template", default: "standard", null: false
    t.integer "companion_id"
    t.index ["account_id", "user_id"], name: "index_card_issue_records_on_account_id_and_user_id"
    t.index ["card_id"], name: "index_card_issue_records_on_card_id"
    t.index ["idempotency_key"], name: "index_card_issue_records_on_idempotency_key", unique: true
  end

  create_table "card_products", force: :cascade do |t|
    t.string "card_front_image_file_id"
    t.string "card_back_image_file_id"
    t.string "status", null: false
    t.string "modality", default: "physical", null: false
    t.string "external_id", null: false
    t.string "bank_client", default: "fbo", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "default", default: false, null: false
    t.boolean "eligible_joint", default: false
    t.boolean "eligible_individual", default: false
    t.string "primary_color"
    t.string "secondary_color"
    t.string "internal_name"
    t.string "icon_top_color", default: "3EB579", null: false
    t.string "icon_bottom_color", default: "0D342D", null: false
    t.integer "position", default: 0, null: false
    t.text "restricted_mids", default: [], null: false, array: true
    t.boolean "eligible_companion", default: false, null: false
    t.index ["default", "modality", "bank_client"], name: "index_card_products_on_default_and_modality_and_bank_client"
    t.index ["eligible_companion"], name: "index_card_products_on_eligible_companion"
    t.index ["position"], name: "index_card_products_on_position"
    t.index ["status"], name: "index_card_products_on_status"
  end

  create_table "cards", force: :cascade do |t|
    t.integer "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status", default: "unactivated", null: false
    t.datetime "activated_at", precision: nil
    t.datetime "last_transaction_at", precision: nil
    t.string "last_four", null: false
    t.string "tp_id", null: false
    t.integer "user_id", null: false
    t.boolean "demo", default: false, null: false
    t.string "bank_client", default: "miser", null: false
    t.integer "card_product_id"
    t.boolean "pin_is_set", default: false, null: false
    t.datetime "terminated_at", precision: nil
    t.string "termination_reason"
    t.datetime "first_transaction_at", precision: nil
    t.string "fulfillment_status"
    t.date "shipped_on"
    t.string "modality", default: "physical", null: false
    t.string "name"
    t.datetime "locked_by_account_at", precision: nil
    t.datetime "replacement_requested_at", precision: nil
    t.datetime "update_initial_limit_at", precision: nil
    t.datetime "updated_initial_limit_at", precision: nil
    t.string "expiration"
    t.string "template", default: "standard", null: false
    t.boolean "terminate_after_first_use", default: false, null: false
    t.integer "position"
    t.integer "companion_id"
    t.boolean "admin_frozen", default: false, null: false
    t.datetime "admin_frozen_at"
    t.bigint "internal_counterparty_id"
    t.boolean "cards_plus", default: false
    t.index ["account_id"], name: "index_cards_on_account_id"
    t.index ["activated_at"], name: "index_cards_on_activated_at"
    t.index ["admin_frozen"], name: "index_cards_on_admin_frozen"
    t.index ["card_product_id"], name: "index_cards_on_card_product_id"
    t.index ["companion_id"], name: "index_cards_on_companion_id"
    t.index ["demo"], name: "index_cards_on_demo"
    t.index ["last_transaction_at"], name: "index_cards_on_last_transaction_at"
    t.index ["modality"], name: "index_cards_on_modality"
    t.index ["status"], name: "index_cards_on_status"
    t.index ["tp_id"], name: "index_cards_on_tp_id", unique: true
    t.index ["update_initial_limit_at", "updated_initial_limit_at"], name: "limit_timestamps"
    t.index ["user_id"], name: "index_cards_on_user_id"
  end

  create_table "categories", force: :cascade do |t|
    t.string "name", null: false
    t.string "hashtag", null: false
    t.string "grouping", default: "spend", null: false
    t.boolean "custom", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "frequently_used", default: false
    t.bigint "team_id"
    t.index ["custom"], name: "index_categories_on_custom"
    t.index ["grouping"], name: "index_categories_on_grouping"
    t.index ["name"], name: "index_categories_on_name"
    t.index ["team_id", "name"], name: "index_categories_on_team_id_and_name", unique: true
    t.index ["team_id"], name: "index_categories_on_team_id"
  end

  create_table "category_trackings", force: :cascade do |t|
    t.integer "category_id", null: false
    t.string "scope", null: false
    t.integer "amount_in_cents", default: 0, null: false
    t.integer "creator_id", null: false
    t.integer "last_editor_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id", "scope"], name: "index_category_trackings_on_category_id_and_scope", unique: true
  end

  create_table "check_deposits", force: :cascade do |t|
    t.integer "creator_id", null: false
    t.integer "to_id", null: false
    t.string "to_type", null: false
    t.integer "amount_in_cents", null: false
    t.string "memo"
    t.string "front_image_file_name"
    t.string "back_image_file_name"
    t.string "tp_id"
    t.datetime "submitted_at", precision: nil
    t.string "os_name"
    t.string "os_version"
    t.string "front_tp_file_id"
    t.string "back_tp_file_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "tp_status"
    t.string "tp_error"
    t.datetime "completion_estimate", precision: nil
    t.datetime "transaction_appeared_at", precision: nil
    t.boolean "no_error_notify", default: false, null: false
    t.integer "account_id", null: false
    t.datetime "sent_at", precision: nil
    t.string "release_status"
    t.datetime "notifications_sent_at", precision: nil
    t.index ["account_id"], name: "index_check_deposits_on_account_id"
    t.index ["creator_id"], name: "index_check_deposits_on_creator_id"
    t.index ["to_id", "to_type"], name: "index_check_deposits_on_to_id_and_to_type"
    t.index ["tp_id"], name: "index_check_deposits_on_tp_id", unique: true
    t.index ["tp_status"], name: "index_check_deposits_on_tp_status"
    t.index ["transaction_appeared_at"], name: "index_check_deposits_on_transaction_appeared_at"
  end

  create_table "cohorts", force: :cascade do |t|
    t.string "name", null: false
    t.text "features", default: [], null: false, array: true
    t.boolean "active", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_cohorts_on_active"
    t.index ["name"], name: "index_cohorts_on_name"
  end

  create_table "comment_read_receipts", force: :cascade do |t|
    t.integer "comment_id", null: false
    t.integer "user_id", null: false
    t.datetime "read_at", precision: nil, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["comment_id"], name: "index_comment_read_receipts_on_comment_id"
    t.index ["user_id"], name: "index_comment_read_receipts_on_user_id"
  end

  create_table "comments", force: :cascade do |t|
    t.string "body", null: false
    t.integer "creator_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "conversation_id"
    t.datetime "deleted_at", precision: nil
    t.datetime "deleted_by_id", precision: nil
    t.string "creator_type", null: false
    t.string "link_target"
    t.string "stripped_body"
    t.string "asset_key"
    t.string "asset_type"
    t.string "format", default: "text", null: false
    t.integer "asset_deleted_by_id"
    t.datetime "asset_deleted_at", precision: nil
    t.string "comment_type"
    t.integer "asset_id"
    t.boolean "flagged_for_sam", default: false, null: false
    t.datetime "sam_processed_at"
    t.integer "user_rating"
    t.datetime "user_rated_at"
    t.integer "external_api_log_id"
    t.integer "cx_rating"
    t.datetime "receipt_verification_run_at"
    t.boolean "sam_responded", default: false, null: false
    t.string "cx_feedback_text"
    t.string "sam_rating"
    t.index ["asset_id"], name: "index_comments_on_asset_id"
    t.index ["comment_type"], name: "index_comments_on_comment_type"
    t.index ["conversation_id"], name: "index_comments_on_conversation_id"
    t.index ["creator_type", "creator_id"], name: "index_comments_on_creator_type_and_creator_id"
    t.index ["deleted_at"], name: "index_comments_on_deleted_at"
  end

  create_table "companions", force: :cascade do |t|
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "phone_number", null: false
    t.string "email", null: false
    t.integer "account_id", null: false
    t.integer "host_user_id", null: false
    t.string "identity_id", null: false
    t.date "date_of_birth", null: false
    t.string "external_id"
    t.string "street_address_1", null: false
    t.string "street_address_2"
    t.string "city", null: false
    t.string "state", null: false
    t.string "zipcode", null: false
    t.string "mailing_street_address_1", null: false
    t.string "mailing_street_address_2"
    t.string "mailing_city", null: false
    t.string "mailing_state", null: false
    t.string "mailing_zipcode", null: false
    t.datetime "deleted_at"
    t.integer "deleter_id"
    t.string "deleter_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "onboarded_as_adult", default: false, null: false
    t.index ["account_id"], name: "index_companions_on_account_id"
    t.index ["deleted_at"], name: "index_companions_on_deleted_at"
    t.index ["email", "phone_number"], name: "index_companions_on_email_and_phone_number"
    t.index ["external_id"], name: "index_companions_on_external_id"
    t.index ["identity_id"], name: "index_companions_on_identity_id"
  end

  create_table "content_blocks", force: :cascade do |t|
    t.string "key", null: false
    t.string "content_type", default: "markdown", null: false
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_content_blocks_on_key", unique: true
  end

  create_table "content_updates", force: :cascade do |t|
    t.string "title", null: false
    t.string "body", null: false
    t.integer "creator_id", null: false
    t.integer "app_version"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "image_url"
    t.string "cta_text"
    t.string "cta_location"
    t.string "segment", default: "unrestricted"
    t.index ["app_version"], name: "index_content_updates_on_app_version"
  end

  create_table "conversation_categories", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_conversation_categories_on_name"
  end

  create_table "conversation_category_conversations", force: :cascade do |t|
    t.integer "conversation_id"
    t.integer "conversation_category_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "conversations", force: :cascade do |t|
    t.string "source_type"
    t.integer "source_id"
    t.boolean "chat_enabled", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at", precision: nil
    t.text "subject"
    t.boolean "helpdesk", default: false
    t.integer "assigned_admin_id"
    t.datetime "resolved_at", precision: nil
    t.string "helpdesk_status", default: "pending", null: false
    t.integer "resolved_by_id"
    t.string "label"
    t.string "sublabel"
    t.datetime "received_helpdesk_autoresponse", precision: nil
    t.string "code", default: "general", null: false
    t.boolean "product_raised", default: false, null: false
    t.string "status", default: "unread", null: false
    t.boolean "is_welcome", default: false
    t.date "reminder_date"
    t.bigint "team_id"
    t.datetime "sam_disabled_at"
    t.index ["assigned_admin_id"], name: "index_conversations_on_assigned_admin_id"
    t.index ["chat_enabled"], name: "index_conversations_on_chat_enabled"
    t.index ["code"], name: "index_conversations_on_code"
    t.index ["deleted_at"], name: "index_conversations_on_deleted_at"
    t.index ["helpdesk"], name: "index_conversations_on_helpdesk"
    t.index ["helpdesk_status"], name: "index_conversations_on_helpdesk_status"
    t.index ["label"], name: "index_conversations_on_label"
    t.index ["product_raised"], name: "index_conversations_on_product_raised"
    t.index ["reminder_date", "status"], name: "index_conversations_on_reminder_date_and_status"
    t.index ["reminder_date"], name: "index_conversations_on_reminder_date"
    t.index ["resolved_at"], name: "index_conversations_on_resolved_at"
    t.index ["resolved_by_id"], name: "index_conversations_on_resolved_by_id"
    t.index ["source_type", "source_id"], name: "index_conversations_on_source_type_and_source_id"
    t.index ["status"], name: "index_conversations_on_status"
    t.index ["team_id"], name: "index_conversations_on_team_id"
  end

  create_table "counterparties", force: :cascade do |t|
    t.string "name_on_account", null: false
    t.string "account_type", null: false
    t.string "mask"
    t.string "street_line_1"
    t.string "street_line_2"
    t.string "city"
    t.string "state"
    t.string "postal_code"
    t.integer "creator_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "archived_tp_id"
    t.string "plaid_access_token"
    t.string "plaid_public_token"
    t.string "plaid_verification_status"
    t.string "plaid_account_id"
    t.string "plaid_institution_id"
    t.string "plaid_institution_name"
    t.string "name"
    t.datetime "deleted_at", precision: nil
    t.integer "deleted_by_id"
    t.string "plaid_webhook_id"
    t.boolean "linked", default: true, null: false
    t.datetime "plaid_verification_expired_at", precision: nil
    t.integer "last_current_balance", default: 0, null: false
    t.integer "last_available_balance", default: 0, null: false
    t.datetime "last_balance_updates_at", precision: nil
    t.boolean "identity_passed", default: false, null: false
    t.string "scope", default: "personal"
    t.string "email"
    t.string "context", default: "transfer", null: false
    t.integer "account_id"
    t.string "payment_method", default: "ach"
    t.string "bank_name"
    t.string "bank_street_line_1"
    t.string "bank_street_line_2"
    t.string "bank_city"
    t.string "bank_state"
    t.string "bank_postal_code"
    t.string "plaid_client"
    t.boolean "plaid_link_offline", default: false, null: false
    t.string "plaid_status"
    t.datetime "plaid_data_first_load_at", precision: nil
    t.datetime "sardine_synced_at", precision: nil
    t.string "sardine_status"
    t.boolean "balances_supported"
    t.datetime "sardine_initially_synced_at", precision: nil
    t.boolean "plaid_provided_balance", default: false, null: false
    t.text "plaid_supported_products", default: [], array: true
    t.string "zeta_identity_assessment", default: "unknown", null: false
    t.datetime "blacklisted_at", precision: nil
    t.string "encrypted_account_number"
    t.string "cached_routing_number"
    t.string "risk_score"
    t.integer "risk_overrider_id"
    t.datetime "risk_updated_at", precision: nil
    t.datetime "plaid_historical_update_completed_at", precision: nil
    t.string "internal_notes"
    t.string "astra_id"
    t.boolean "astra_push_enabled", default: false
    t.boolean "astra_pull_enabled", default: false
    t.string "astra_status"
    t.date "expiration_date"
    t.boolean "astra_address_verified", default: false
    t.string "astra_interchange_category"
    t.boolean "astra_removed", default: false
    t.string "tokenized_card_number"
    t.string "tokenized_card_security_code"
    t.index ["account_id", "context"], name: "index_counterparties_on_account_id_and_context", unique: true
    t.index ["account_id"], name: "index_counterparties_on_account_id"
    t.index ["archived_tp_id"], name: "index_counterparties_on_archived_tp_id"
    t.index ["astra_id", "creator_id", "deleted_at"], name: "cp_astra_unique", unique: true
    t.index ["astra_id"], name: "index_counterparties_on_astra_id"
    t.index ["astra_status"], name: "index_counterparties_on_astra_status"
    t.index ["blacklisted_at"], name: "index_counterparties_on_blacklisted_at"
    t.index ["cached_routing_number"], name: "index_counterparties_on_cached_routing_number"
    t.index ["context"], name: "index_counterparties_on_context"
    t.index ["creator_id"], name: "index_counterparties_on_creator_id"
    t.index ["deleted_at"], name: "index_counterparties_on_deleted_at"
    t.index ["encrypted_account_number"], name: "index_counterparties_on_encrypted_account_number"
    t.index ["identity_passed"], name: "index_counterparties_on_identity_passed"
    t.index ["last_balance_updates_at"], name: "index_counterparties_on_last_balance_updates_at"
    t.index ["linked"], name: "index_counterparties_on_linked"
    t.index ["payment_method"], name: "index_counterparties_on_payment_method"
    t.index ["plaid_access_token"], name: "index_counterparties_on_plaid_access_token"
    t.index ["plaid_account_id"], name: "index_counterparties_on_plaid_account_id"
    t.index ["plaid_verification_expired_at"], name: "index_counterparties_on_plaid_verification_expired_at"
    t.index ["risk_score"], name: "index_counterparties_on_risk_score"
    t.index ["sardine_synced_at"], name: "index_counterparties_on_sardine_synced_at"
    t.index ["zeta_identity_assessment"], name: "index_counterparties_on_zeta_identity_assessment"
  end

  create_table "cx_attachments", force: :cascade do |t|
    t.integer "cx_email_id", null: false
    t.integer "admin_id", null: false
    t.string "file_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["admin_id"], name: "index_cx_attachments_on_admin_id"
    t.index ["cx_email_id"], name: "index_cx_attachments_on_cx_email_id"
  end

  create_table "cx_complaint_trans", force: :cascade do |t|
    t.integer "tran_id", null: false
    t.integer "cx_complaint_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "relation_type", default: "submitted_for_chargeback", null: false
    t.string "dispute_id"
    t.index ["cx_complaint_id", "tran_id", "relation_type"], name: "index_cx_complaint_trans_on_complaint_tran_and_relation_type", unique: true
    t.index ["cx_complaint_id"], name: "index_cx_complaint_trans_on_cx_complaint_id"
    t.index ["tran_id"], name: "index_cx_complaint_trans_on_tran_id"
  end

  create_table "cx_complaints", force: :cascade do |t|
    t.string "cx_lead"
    t.string "creator_type", null: false
    t.integer "creator_id", null: false
    t.integer "requester_id"
    t.integer "conversation_id"
    t.date "date_of_complaint", null: false
    t.text "description", null: false
    t.text "resolution"
    t.boolean "raised_to_compliance", default: false, null: false
    t.string "status", null: false
    t.string "tag", null: false
    t.string "sub_tag"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "reported_to_regulatory_authority", default: false
    t.boolean "escalate_to_piermont", default: false
    t.date "date_of_resolution"
    t.string "received_by"
    t.string "reported_by"
    t.string "complaint_origin", default: "customer", null: false
    t.datetime "escalated_to_piermont_at"
    t.index ["complaint_origin"], name: "index_cx_complaints_on_complaint_origin"
  end

  create_table "cx_emails", force: :cascade do |t|
    t.string "from", null: false
    t.string "to", null: false
    t.string "subject", null: false
    t.text "content", null: false
    t.datetime "delivered_at", precision: nil
    t.integer "status_code"
    t.integer "sender_id"
    t.string "sender_type"
    t.string "direction", null: false
    t.integer "conversation_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "archived_by_id"
    t.datetime "archived_at", precision: nil
    t.integer "root_email_id"
    t.string "context", null: false
    t.string "reply_token"
    t.index ["archived_at"], name: "index_cx_emails_on_archived_at"
    t.index ["conversation_id"], name: "index_cx_emails_on_conversation_id"
    t.index ["from"], name: "index_cx_emails_on_from"
    t.index ["root_email_id"], name: "index_cx_emails_on_root_email_id"
    t.index ["sender_type", "sender_id"], name: "index_cx_emails_on_sender_type_and_sender_id"
  end

  create_table "data_sharing_opt_ins", force: :cascade do |t|
    t.jsonb "integration_metadata", default: {}, null: false
    t.datetime "last_update_at", precision: nil
    t.datetime "opted_in_at", precision: nil
    t.datetime "opted_out_at", precision: nil
    t.string "partner"
    t.string "external_id"
    t.bigint "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "partner"], name: "index_data_sharing_opt_ins_on_user_id_and_partner", unique: true
    t.index ["user_id"], name: "index_data_sharing_opt_ins_on_user_id"
  end

  create_table "decryption_logs", force: :cascade do |t|
    t.integer "decrypter_id", null: false
    t.integer "source_id", null: false
    t.string "source_type", null: false
    t.string "field", null: false
    t.string "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "result"
    t.string "decrypter_type", null: false
    t.index ["decrypter_type", "decrypter_id"], name: "index_decryption_logs_on_decrypter_type_and_decrypter_id"
    t.index ["field"], name: "index_decryption_logs_on_field"
    t.index ["result"], name: "index_decryption_logs_on_result"
    t.index ["source_id", "source_type"], name: "index_decryption_logs_on_source_id_and_source_type"
  end

  create_table "deferred_transfers", force: :cascade do |t|
    t.integer "from_id", null: false
    t.string "from_type", null: false
    t.integer "amount_in_cents", null: false
    t.integer "trigger_object_id", null: false
    t.string "trigger_object_type", null: false
    t.string "trigger", null: false
    t.datetime "processed_at"
    t.string "status", default: "pending", null: false
    t.string "error_message"
    t.datetime "expired_at"
    t.integer "creator_id", null: false
    t.string "creator_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "resolved_object_type"
    t.integer "resolved_object_id"
    t.index ["from_id", "from_type"], name: "index_deferred_transfers_on_from_id_and_from_type"
    t.index ["resolved_object_type", "resolved_object_id"], name: "deferred_resolved_object"
    t.index ["trigger_object_id", "trigger_object_type"], name: "deferred_trigger_obj"
  end

  create_table "device_pins", force: :cascade do |t|
    t.integer "code"
    t.integer "pfm_user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_device_pins_on_code"
    t.index ["pfm_user_id"], name: "index_device_pins_on_pfm_user_id"
  end

  create_table "device_registrations", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name"
    t.string "duuid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "device_name"
    t.string "platform"
    t.index ["duuid"], name: "index_device_registrations_on_duuid"
    t.index ["user_id"], name: "index_device_registrations_on_user_id"
  end

  create_table "device_tokens", force: :cascade do |t|
    t.integer "user_id"
    t.string "token"
    t.boolean "active", default: true
    t.string "env"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "platform"
    t.string "name"
  end

  create_table "digital_wallet_tokens", force: :cascade do |t|
    t.string "external_id", null: false
    t.bigint "card_id", null: false
    t.jsonb "fulfillment", default: {}, null: false
    t.string "status", null: false
    t.string "token_requestor_id"
    t.string "token_requestor_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "api_response", default: {}, null: false
    t.string "device_name"
    t.string "device_type"
    t.string "device_location"
    t.string "device_id"
    t.string "pan_reference_id"
    t.string "token_reference_id"
    t.string "token_pan_last4"
    t.string "network"
    t.datetime "external_created_at"
    t.datetime "external_updated_at"
    t.datetime "card_owner_notified_at"
    t.index ["card_id", "status"], name: "index_digital_wallet_tokens_on_card_id_and_status"
    t.index ["card_id"], name: "index_digital_wallet_tokens_on_card_id"
    t.index ["external_id"], name: "index_digital_wallet_tokens_on_external_id", unique: true
    t.index ["token_requestor_name"], name: "index_digital_wallet_tokens_on_token_requestor_name"
  end

  create_table "disbursements", force: :cascade do |t|
    t.integer "creator_id", null: false
    t.jsonb "effects", default: {}, null: false
    t.integer "source_id"
    t.string "source_type"
    t.datetime "processed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_disbursements_on_creator_id"
    t.index ["processed_at"], name: "index_disbursements_on_processed_at"
    t.index ["source_id", "source_type"], name: "index_disbursements_on_source_id_and_source_type"
  end

  create_table "documentation_requests", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "source_type"
    t.bigint "source_id"
    t.string "file_request_link"
    t.text "requested_documents", default: [], array: true
    t.string "internal_note"
    t.datetime "sent_at", precision: nil
    t.datetime "completed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "folder_id"
    t.datetime "reminder_sent_at", precision: nil
    t.datetime "docs_uploaded_at", precision: nil
    t.integer "companion_id"
    t.index ["companion_id"], name: "index_documentation_requests_on_companion_id"
    t.index ["source_type", "source_id"], name: "index_documentation_requests_on_source_type_and_source_id", unique: true
    t.index ["user_id"], name: "index_documentation_requests_on_user_id"
  end

  create_table "email_logs", force: :cascade do |t|
    t.integer "user_id"
    t.string "email"
    t.string "mailer_class"
    t.string "mailer"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_email_logs_on_user_id"
  end

  create_table "embedding_versions", force: :cascade do |t|
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "engagement_profiles", force: :cascade do |t|
    t.string "source_type"
    t.bigint "source_id"
    t.integer "monthly_avg_card_spend", default: 0
    t.float "monthly_avg_tx_count", default: 0.0
    t.integer "current_bill_reserve_balance", default: 0
    t.integer "dd_tx_30_day_count", default: 0
    t.integer "sent_wire_count", default: 0
    t.integer "spend_from_tx_count", default: 0
    t.integer "total_goal_balance", default: 0
    t.datetime "first_vip_interest_paid_at", precision: nil
    t.integer "support_comment_30_day_count", default: 0
    t.integer "card_decline_percent", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source_type", "source_id"], name: "index_engagement_profiles_on_source"
  end

  create_table "error_logs", force: :cascade do |t|
    t.integer "source_id"
    t.string "source_type"
    t.text "message", null: false
    t.string "location"
    t.datetime "reviewed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "data", default: {}, null: false
    t.boolean "no_notify", default: false
    t.string "escalation", default: "none", null: false
    t.index ["source_id", "source_type"], name: "index_error_logs_on_source_id_and_source_type"
  end

  create_table "external_accounts", force: :cascade do |t|
    t.string "plaid_institution_id"
    t.string "plaid_access_token"
    t.string "plaid_id"
    t.string "plaid_public_token"
    t.string "plaid_webhook_id"
    t.integer "balance_in_cents"
    t.integer "apr_percentage_x_100"
    t.string "apr_type"
    t.integer "balance_in_cents_subject_to_apr"
    t.integer "interest_charge_amount_in_cents"
    t.boolean "is_overdue"
    t.integer "last_payment_amount_in_cents"
    t.date "last_payment_date"
    t.integer "last_statement_balance_in_cents"
    t.string "last_statement_issue_date"
    t.integer "minimum_payment_amount_in_cents"
    t.date "next_payment_due_date"
    t.integer "creator_id"
    t.datetime "last_data_update_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.boolean "linked"
    t.datetime "unlinked_first_at", precision: nil
    t.string "account_type"
    t.string "mask"
    t.integer "limit_in_cents"
    t.string "official_name"
    t.datetime "deleted_at", precision: nil
    t.integer "deleted_by_id"
    t.index ["account_type"], name: "index_external_accounts_on_account_type"
    t.index ["creator_id"], name: "index_external_accounts_on_creator_id"
    t.index ["deleted_at"], name: "index_external_accounts_on_deleted_at"
    t.index ["linked"], name: "index_external_accounts_on_linked"
    t.index ["plaid_access_token"], name: "index_external_accounts_on_plaid_access_token"
    t.index ["plaid_id"], name: "index_external_accounts_on_plaid_id"
    t.index ["plaid_webhook_id"], name: "index_external_accounts_on_plaid_webhook_id"
  end

  create_table "external_api_logs", force: :cascade do |t|
    t.integer "source_id"
    t.string "source_type"
    t.string "status"
    t.string "status_code"
    t.jsonb "response_data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "transaction_id", default: -> { "uuid_generate_v4()" }, null: false
    t.string "service"
    t.string "code"
  end

  create_table "external_keys", force: :cascade do |t|
    t.string "scope", null: false
    t.string "client", null: false
    t.integer "source_id", null: false
    t.string "source_type", null: false
    t.string "token", null: false
    t.datetime "deactivated_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client", "scope"], name: "index_external_keys_on_client_and_scope"
    t.index ["deactivated_at"], name: "index_external_keys_on_deactivated_at"
    t.index ["source_id", "source_type", "client", "scope"], name: "ext_keys_source_and_scope", unique: true
    t.index ["token"], name: "index_external_keys_on_token"
  end

  create_table "external_transactions", force: :cascade do |t|
    t.string "source_type", null: false
    t.integer "source_id", null: false
    t.string "account_id"
    t.date "date", null: false
    t.integer "amount_in_cents", null: false
    t.string "iso_currency_code"
    t.string "name", null: false
    t.boolean "pending", default: false, null: false
    t.string "transaction_type"
    t.string "transaction_id", null: false
    t.text "categories", array: true
    t.jsonb "payment_meta"
    t.jsonb "location"
    t.string "payment_channel"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "category_id"
    t.string "merchant_name"
    t.string "pending_transaction_id"
    t.index ["date"], name: "index_external_transactions_on_date"
    t.index ["source_type", "source_id", "date"], name: "external_tx_on_source_and_date"
    t.index ["source_type", "source_id", "transaction_id"], name: "external_tx_on_source_and_tx_id"
    t.index ["transaction_id"], name: "index_external_transactions_on_transaction_id", unique: true
  end

  create_table "fake_generators", force: :cascade do |t|
    t.string "job_type"
    t.jsonb "job_data"
    t.jsonb "result_data"
    t.datetime "processed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "fbo_pending_migrations", force: :cascade do |t|
    t.bigint "user_id"
    t.string "date_of_birth"
    t.string "ssn_token"
    t.string "ssn_last_4"
    t.string "city"
    t.string "state"
    t.string "street_address_1"
    t.string "street_address_2"
    t.string "zipcode"
    t.string "mailing_city"
    t.string "mailing_state"
    t.string "mailing_street_address_1"
    t.string "mailing_street_address_2"
    t.string "mailing_zipcode"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.datetime "completed_at", precision: nil
    t.string "status", default: "unstarted", null: false
    t.index ["user_id"], name: "index_fbo_pending_migrations_on_user_id"
  end

  create_table "feature_accesses", force: :cascade do |t|
    t.bigint "owner_id", null: false
    t.bigint "feature_id", null: false
    t.datetime "activated_at", precision: nil
    t.bigint "admin_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "owner_type", default: "User", null: false
    t.index ["admin_id"], name: "index_feature_accesses_on_admin_id"
    t.index ["feature_id"], name: "index_feature_accesses_on_feature_id"
    t.index ["owner_id", "owner_type", "feature_id"], name: "feature-access-uniq", unique: true
    t.index ["owner_id", "owner_type"], name: "index_feature_accesses_on_owner_id_and_owner_type"
    t.index ["owner_id"], name: "index_feature_accesses_on_owner_id"
  end

  create_table "features", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "type", default: "UserFeature", null: false
    t.index ["name"], name: "index_features_on_name", unique: true
  end

  create_table "household_users", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "household_id", null: false
    t.string "role", default: "member", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["household_id"], name: "index_household_users_on_household_id"
    t.index ["user_id", "household_id", "role"], name: "index_household_users_on_user_id_and_household_id_and_role"
    t.index ["user_id", "household_id"], name: "index_household_users_on_user_id_and_household_id", unique: true
    t.index ["user_id"], name: "index_household_users_on_user_id"
  end

  create_table "households", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
  end

  create_table "idempotency_keys", force: :cascade do |t|
    t.string "key", null: false
    t.string "location"
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_idempotency_keys_on_key", unique: true
    t.index ["user_id"], name: "index_idempotency_keys_on_user_id"
  end

  create_table "incoming_ach_data", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "account_type"
    t.integer "amount_in_cents", null: false
    t.string "bank_external_id"
    t.string "company_desc"
    t.string "company_external_id"
    t.string "company_name"
    t.datetime "external_created_at"
    t.string "description"
    t.date "effective_date"
    t.string "external_id"
    t.string "name"
    t.string "org_id"
    t.string "original_transaction_id"
    t.text "related_transaction_ids", null: false, array: true
    t.string "sec_code"
    t.string "status"
    t.string "trace_number"
    t.string "transaction_code"
    t.datetime "external_updated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "direction"
    t.jsonb "nacha_body", default: {}, null: false
    t.string "risk_score"
    t.jsonb "confidence_scores", default: {}, null: false
    t.bigint "paycheck_stream_id"
    t.boolean "paycheck_detected", default: false, null: false
    t.datetime "enriched_at"
    t.integer "vendor_id"
    t.integer "vendor_matcher_id"
    t.string "vendor_name"
    t.index ["account_id", "effective_date"], name: "index_incoming_ach_data_on_account_id_and_effective_date"
    t.index ["external_id"], name: "index_incoming_ach_data_on_external_id", unique: true
    t.index ["name", "company_external_id", "account_id"], name: "index_incoming_ach_data_on_name_company_id_account_id"
    t.index ["original_transaction_id"], name: "index_incoming_ach_data_on_original_transaction_id"
    t.index ["paycheck_stream_id"], name: "index_incoming_ach_data_on_paycheck_stream_id"
    t.index ["status"], name: "index_incoming_ach_data_on_status"
  end

  create_table "info_change_requests", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "approved_by_id"
    t.datetime "approved_at", precision: nil
    t.string "status", default: "pending", null: false
    t.string "admin_note"
    t.date "date_of_birth"
    t.string "legal_first_name"
    t.string "ssn_token"
    t.string "ssn_last_4"
    t.string "street_address_1"
    t.string "street_address_2"
    t.string "zipcode"
    t.string "city"
    t.string "state"
    t.string "mailing_street_address_1"
    t.string "mailing_street_address_2"
    t.string "mailing_city"
    t.string "mailing_state"
    t.string "mailing_zipcode"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "apply_to", default: [], null: false, array: true
    t.datetime "reminder_sent_at", precision: nil
    t.index ["approved_by_id"], name: "index_info_change_requests_on_approved_by_id"
    t.index ["user_id"], name: "index_info_change_requests_on_user_id"
  end

  create_table "internal_account_trans", force: :cascade do |t|
    t.integer "account_balance_in_cents"
    t.integer "amount_in_cents", null: false
    t.string "check_number"
    t.date "date", null: false
    t.string "desc"
    t.datetime "extended_timestamp", precision: nil
    t.string "external_type"
    t.string "fingerprint"
    t.text "related_transfer_ids", default: [], null: false, array: true
    t.string "summary"
    t.string "type_source"
    t.integer "internal_account_id", null: false
    t.string "ach_id"
    t.string "billpay_payment_id"
    t.string "book_id"
    t.string "check_id"
    t.string "external_id", null: false
    t.string "trace_id"
    t.string "wire_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_internal_account_trans_on_external_id"
    t.index ["internal_account_id", "external_id"], name: "iat_account_and_external_lookup"
    t.index ["trace_id"], name: "index_internal_account_trans_on_trace_id"
  end

  create_table "internal_accounts", force: :cascade do |t|
    t.string "bank_client", null: false
    t.string "key", null: false
    t.string "purpose"
    t.string "mask"
    t.boolean "active", default: true, null: false
    t.integer "last_current_balance_in_cents"
    t.integer "last_available_balance_in_cents"
    t.datetime "balances_updated_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "external_id"
    t.index ["active"], name: "index_internal_accounts_on_active"
    t.index ["bank_client"], name: "index_internal_accounts_on_bank_client"
    t.index ["external_id"], name: "index_internal_accounts_on_external_id", unique: true
    t.index ["key"], name: "index_internal_accounts_on_key"
  end

  create_table "internal_adjustments", force: :cascade do |t|
    t.string "creator_type", null: false
    t.integer "creator_id", null: false
    t.string "from_type", null: false
    t.integer "from_id", null: false
    t.string "to_type", null: false
    t.integer "to_id", null: false
    t.string "code", null: false
    t.integer "amount_in_cents", null: false
    t.string "source_type"
    t.integer "source_id"
    t.string "idempotency_key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "processing_initiated_at", precision: nil
    t.datetime "processing_completed_at", precision: nil
    t.text "reason"
    t.string "status"
    t.datetime "canceled_at", precision: nil
    t.string "error_message"
    t.string "subcode"
    t.integer "realized_amount_in_cents", default: 0, null: false
    t.index ["code"], name: "index_internal_adjustments_on_code"
    t.index ["creator_type", "creator_id"], name: "index_internal_adjustments_on_creator_type_and_creator_id"
    t.index ["from_type", "from_id"], name: "index_internal_adjustments_on_from_type_and_from_id"
    t.index ["idempotency_key"], name: "index_internal_adjustments_on_idempotency_key", unique: true
    t.index ["source_type", "source_id"], name: "index_internal_adjustments_on_source_type_and_source_id"
    t.index ["status"], name: "index_internal_adjustments_on_status"
    t.index ["to_type", "to_id"], name: "index_internal_adjustments_on_to_type_and_to_id"
  end

  create_table "invitations", force: :cascade do |t|
    t.integer "sender_id", null: false
    t.string "email", null: false
    t.string "phone_number", null: false
    t.text "body", default: ""
    t.text "subject", default: ""
    t.datetime "delivered_at", precision: nil
    t.string "verification_code", null: false
    t.datetime "claimed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "claim_token", null: false
    t.string "first_name"
    t.string "last_name"
    t.integer "account_id"
    t.string "invitation_type", default: "new_account", null: false
    t.datetime "deleted_at"
    t.string "deleter_type"
    t.bigint "deleter_id"
    t.datetime "expires_at"
    t.integer "existing_user_id"
    t.datetime "expired_at"
    t.datetime "claim_started_at"
    t.datetime "declined_at"
    t.integer "claimer_id"
    t.datetime "full_claimed_at"
    t.integer "account_application_id"
    t.boolean "is_new_to_household", default: true
    t.string "subtype"
    t.string "persona", default: "partner"
    t.string "claimer_type", default: "User"
    t.index ["account_id"], name: "index_invitations_on_account_id"
    t.index ["claim_token"], name: "index_invitations_on_claim_token", unique: true
    t.index ["claimer_id"], name: "index_invitations_on_claimer_id"
    t.index ["deleted_at"], name: "index_invitations_on_deleted_at"
    t.index ["email"], name: "index_invitations_on_email"
    t.index ["existing_user_id"], name: "index_invitations_on_existing_user_id"
    t.index ["expired_at"], name: "index_invitations_on_expired_at"
    t.index ["expires_at"], name: "index_invitations_on_expires_at"
    t.index ["sender_id"], name: "index_invitations_on_sender_id"
  end

  create_table "kpi_records", force: :cascade do |t|
    t.string "range_type", null: false
    t.datetime "range_start", precision: nil, null: false
    t.jsonb "data", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "scope"
    t.index ["range_start", "scope", "range_type"], name: "index_kpi_records_on_range_start_and_scope_and_range_type", unique: true
    t.index ["scope"], name: "index_kpi_records_on_scope"
  end

  create_table "kyc_data", force: :cascade do |t|
    t.integer "person_application_id"
    t.string "object_id"
    t.jsonb "middesk_full"
    t.jsonb "middesk"
    t.string "apply_true"
    t.datetime "external_updated_at", precision: nil
    t.string "external_id"
    t.jsonb "alloy_full"
    t.jsonb "alloy"
    t.datetime "external_created_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "outcome"
    t.text "outcome_reasons", default: [], array: true
    t.datetime "processed_at", precision: nil
    t.index ["external_id"], name: "index_kyc_data_on_external_id", unique: true
    t.index ["object_id"], name: "index_kyc_data_on_object_id", unique: true
    t.index ["person_application_id"], name: "index_kyc_data_on_person_application_id"
  end

  create_table "ledger_items", force: :cascade do |t|
    t.integer "subaccount_id", null: false
    t.integer "source_id", null: false
    t.string "source_type", null: false
    t.integer "debit_amount_in_cents", default: 0, null: false
    t.integer "credit_amount_in_cents", default: 0, null: false
    t.integer "ending_balance_in_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "originated_from"
    t.string "notes"
    t.index ["source_id", "source_type"], name: "index_ledger_items_on_source_id_and_source_type"
    t.index ["subaccount_id"], name: "index_ledger_items_on_subaccount_id"
  end

  create_table "limit_restriction_changes", force: :cascade do |t|
    t.bigint "limit_restriction_id"
    t.integer "amount_in_cents"
    t.date "process_on"
    t.datetime "processed_at", precision: nil
    t.string "notes"
    t.string "creator_type"
    t.integer "creator_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["limit_restriction_id", "processed_at"], name: "by_lre_and_processed_at"
    t.index ["process_on"], name: "index_limit_restriction_changes_on_process_on"
    t.index ["processed_at"], name: "index_limit_restriction_changes_on_processed_at"
  end

  create_table "limit_restrictions", force: :cascade do |t|
    t.string "limited_object_type", null: false
    t.integer "limited_object_id", null: false
    t.string "limit_type", null: false
    t.integer "amount_in_cents", null: false
    t.string "period", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "amount_updated_at", precision: nil
    t.datetime "last_synced_at", precision: nil
    t.text "restricted_mccs", default: [], array: true
    t.integer "admin_overrider_id"
    t.date "revert_on"
    t.datetime "user_set_limit_at"
    t.datetime "user_set_restricted_mccs_at"
    t.index ["limit_type"], name: "index_limit_restrictions_on_limit_type"
    t.index ["limited_object_type", "limited_object_id", "limit_type", "period"], name: "unique_limit_restriction_lockout", unique: true
    t.index ["period"], name: "index_limit_restrictions_on_period"
    t.index ["revert_on"], name: "index_limit_restrictions_on_revert_on"
  end

  create_table "link_logs", force: :cascade do |t|
    t.integer "user_id", null: false
    t.jsonb "data", null: false
    t.string "source", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_link_logs_on_user_id"
  end

  create_table "loss_records", force: :cascade do |t|
    t.string "category", null: false
    t.integer "loss_in_cents", null: false
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_loss_records_on_account_id"
    t.index ["category", "account_id"], name: "index_loss_records_on_category_and_account_id", unique: true
    t.index ["category"], name: "index_loss_records_on_category"
  end

  create_table "merchant_category_codes", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.boolean "physical_default_active", default: true, null: false
    t.boolean "virtual_default_active", default: true, null: false
    t.boolean "companion_default_active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_merchant_category_codes_on_code", unique: true
    t.index ["companion_default_active"], name: "index_merchant_category_codes_on_companion_default_active"
  end

  create_table "merchants", force: :cascade do |t|
    t.string "external_id", null: false
    t.string "name", null: false
    t.string "mcc", null: false
    t.string "city"
    t.string "state"
    t.string "postal_code"
    t.string "country"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id", "mcc"], name: "index_merchants_on_external_id_and_mcc", unique: true
    t.index ["mcc"], name: "index_merchants_on_mcc"
  end

  create_table "message_digests", force: :cascade do |t|
    t.integer "user_id", null: false
    t.text "comment_ids", default: [], null: false, array: true
    t.datetime "deliver_after", precision: nil, null: false
    t.datetime "delivered_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "scope", default: "user"
    t.index ["deliver_after", "delivered_at"], name: "index_message_digests_on_deliver_after_and_delivered_at"
    t.index ["scope"], name: "index_message_digests_on_scope"
    t.index ["user_id"], name: "index_message_digests_on_user_id"
  end

  create_table "monitoring_enrollments", force: :cascade do |t|
    t.bigint "owner_id", null: false
    t.string "client"
    t.string "enrollment_id"
    t.datetime "enrolled_at", precision: nil
    t.string "monitor_type"
    t.string "ref_type"
    t.bigint "ref_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "owner_type", default: "User", null: false
    t.index ["owner_id", "owner_type", "monitor_type", "client"], name: "index_monitoring_enrollments_on_type_user_and_client", unique: true
    t.index ["owner_id", "owner_type"], name: "index_monitoring_enrollments_on_owner_id_and_owner_type"
    t.index ["ref_type", "ref_id"], name: "index_monitoring_enrollments_on_ref"
  end

  create_table "monthly_account_snapshots", force: :cascade do |t|
    t.integer "month", null: false
    t.integer "year", null: false
    t.integer "account_id", null: false
    t.integer "starting_available_balance_in_cents"
    t.integer "starting_current_balance_in_cents"
    t.integer "ending_available_balance_in_cents"
    t.integer "ending_current_balance_in_cents"
    t.datetime "starting_recorded_at", precision: nil
    t.datetime "ending_recorded_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "interest_amount_in_cents", default: 0, null: false
    t.decimal "interest_rate", precision: 5, scale: 5, default: "0.0", null: false
    t.boolean "dd_payroll"
    t.datetime "dd_payroll_set_at", precision: nil
    t.date "range_start"
    t.datetime "interest_processed_at", precision: nil
    t.string "interest_payment_status"
    t.integer "internal_adjustment_id"
    t.string "interest_payment_errors"
    t.integer "avg_daily_balance_in_cents"
    t.datetime "avg_daily_balance_in_cents_recorded_at"
    t.boolean "avg_daily_balance_enabled", default: false
    t.datetime "avg_daily_balance_enabled_at"
    t.boolean "is_vip", default: false
    t.index ["month", "year", "account_id"], name: "month_snap_uniqueness", unique: true
  end

  create_table "notes", force: :cascade do |t|
    t.integer "source_id", null: false
    t.string "source_type", null: false
    t.string "body", null: false
    t.integer "creator_id", null: false
    t.string "creator_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source_id", "source_type"], name: "index_notes_on_source_id_and_source_type"
  end

  create_table "object_migrations", force: :cascade do |t|
    t.integer "to_id"
    t.string "to_type"
    t.integer "from_id"
    t.string "from_type"
    t.datetime "started_at", precision: nil
    t.datetime "completed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["from_id", "from_type"], name: "index_object_migrations_on_from_id_and_from_type", unique: true
    t.index ["to_id", "to_type"], name: "index_object_migrations_on_to_id_and_to_type", unique: true
  end

  create_table "partner_offer_analytics", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "partner_offer_id"
    t.string "duuid"
    t.string "ip_address"
    t.string "name", null: false
    t.string "source"
    t.string "target"
    t.jsonb "data", default: {}, null: false
    t.datetime "processed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_partner_offer_analytics_on_name"
    t.index ["partner_offer_id"], name: "index_partner_offer_analytics_on_partner_offer_id"
    t.index ["user_id"], name: "index_partner_offer_analytics_on_user_id"
  end

  create_table "partner_offers", force: :cascade do |t|
    t.string "title", null: false
    t.string "description", null: false
    t.string "image_url"
    t.text "body", null: false
    t.string "cta_url"
    t.string "cta_copy"
    t.boolean "active", default: true, null: false
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active", "position"], name: "index_partner_offers_on_active_and_position"
  end

  create_table "paycheck_streams", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.string "company_desc", null: false
    t.string "company_external_id", null: false
    t.string "frequency", null: false
    t.integer "day_one", null: false
    t.integer "day_two"
    t.date "first_occurrence_at", null: false
    t.date "last_occurrence_at", null: false
    t.bigint "owner_id"
    t.string "company_name"
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "average_amount_in_cents"
    t.integer "latest_amount_in_cents"
    t.string "archiver_type"
    t.bigint "archiver_id"
    t.jsonb "cached_schedule", default: []
    t.index ["account_id"], name: "index_paycheck_streams_on_account_id"
    t.index ["archived_at"], name: "index_paycheck_streams_on_archived_at"
    t.index ["archiver_type", "archiver_id"], name: "index_paycheck_streams_on_archiver"
    t.index ["cached_schedule"], name: "index_paycheck_streams_on_cached_schedule", using: :gin
    t.index ["company_external_id", "name", "company_name", "account_id"], name: "index_paycheck_streams_on_company_and_name_and_account_id", unique: true
    t.index ["owner_id"], name: "index_paycheck_streams_on_owner_id"
  end

  create_table "payment_digest_objects", force: :cascade do |t|
    t.bigint "payment_digest_id", null: false
    t.string "payment_type", null: false
    t.bigint "payment_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["payment_digest_id"], name: "index_payment_digest_objects_on_payment_digest_id"
    t.index ["payment_id", "payment_type", "payment_digest_id"], name: "index_payment_digest_objects_on_payment_and_digest", unique: true
  end

  create_table "payment_digests", force: :cascade do |t|
    t.datetime "delivered_at", precision: nil
    t.date "process_date"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["process_date", "user_id"], name: "index_payment_digests_on_process_date_and_user_id", unique: true
    t.index ["user_id"], name: "index_payment_digests_on_user_id"
  end

  create_table "pending_disbursements", force: :cascade do |t|
    t.integer "tran_id", null: false
    t.integer "transfer_id"
    t.string "target_type", null: false
    t.integer "target_id", null: false
    t.date "process_on", null: false
    t.datetime "processed_at", precision: nil
    t.integer "amount_in_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "error_message"
    t.integer "source_id", null: false
    t.string "source_type", null: false
    t.index ["process_on"], name: "index_pending_disbursements_on_process_on"
    t.index ["processed_at"], name: "index_pending_disbursements_on_processed_at"
    t.index ["source_id", "source_type"], name: "index_pending_disbursements_on_source_id_and_source_type"
    t.index ["target_type", "target_id"], name: "index_pending_disbursements_on_target_type_and_target_id"
    t.index ["tran_id", "target_type", "target_id"], name: "pending_disb_tran_target_uniq", unique: true
    t.index ["tran_id"], name: "index_pending_disbursements_on_tran_id"
    t.index ["transfer_id"], name: "index_pending_disbursements_on_transfer_id"
  end

  create_table "person_applications", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "external_id"
    t.datetime "submitted_at", precision: nil
    t.string "bank_client", default: "miser", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "awaiting_documentation", default: false
    t.string "kyc_model", default: "tp_alloy", null: false
    t.string "kyc_status"
    t.string "initial_kyc_status"
    t.datetime "invalidated_at", precision: nil
    t.datetime "kyced_at", precision: nil
    t.string "kyc_evaluation_token"
    t.boolean "kyc_required", default: true
    t.integer "kyced_parent_id"
    t.string "kyc_entity_token"
    t.string "kyc_journey_token"
    t.string "kyc_journey_status"
    t.string "user_type", default: "User", null: false
    t.string "identity_id"
    t.jsonb "submitted_payload", default: {}, null: false
    t.index ["awaiting_documentation"], name: "index_person_applications_on_awaiting_documentation"
    t.index ["external_id"], name: "index_person_applications_on_external_id"
    t.index ["identity_id"], name: "index_person_applications_on_identity_id"
    t.index ["kyc_entity_token"], name: "index_person_applications_on_kyc_entity_token"
    t.index ["kyc_evaluation_token"], name: "index_person_applications_on_kyc_evaluation_token", unique: true
    t.index ["kyc_journey_token"], name: "index_person_applications_on_kyc_journey_token"
    t.index ["kyc_status"], name: "index_person_applications_on_kyc_status"
    t.index ["user_id", "user_type"], name: "index_person_applications_on_user_id_and_user_type"
  end

  create_table "plaid_identity_owners", force: :cascade do |t|
    t.string "names"
    t.string "emails"
    t.integer "counterparty_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone_numbers"
    t.jsonb "confidence_scores", default: {}, null: false
    t.index ["counterparty_id"], name: "index_plaid_identity_owners_on_counterparty_id"
  end

  create_table "plaid_institutions", force: :cascade do |t|
    t.string "external_id"
    t.string "name"
    t.text "logo_base64"
    t.string "primary_color"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_plaid_institutions_on_external_id", unique: true
  end

  create_table "possible_trans", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "name", null: false
    t.string "description"
    t.date "occurred_at", null: false
    t.integer "bill_payment_id"
    t.integer "category_id"
    t.integer "check_deposit_id"
    t.integer "subaccount_id"
    t.integer "prediction_item_id", null: false
    t.integer "transfer_id"
    t.integer "amount_in_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "expired_at", precision: nil
    t.date "display_date", null: false
    t.integer "owner_id"
    t.boolean "zeta_ownership", default: false
    t.date "expire_on"
    t.string "idempotency_key"
    t.index ["account_id"], name: "index_possible_trans_on_account_id"
    t.index ["bill_payment_id"], name: "index_possible_trans_on_bill_payment_id"
    t.index ["category_id"], name: "index_possible_trans_on_category_id"
    t.index ["check_deposit_id"], name: "index_possible_trans_on_check_deposit_id"
    t.index ["display_date"], name: "index_possible_trans_on_display_date"
    t.index ["expire_on", "expired_at"], name: "index_possible_trans_on_expire_on_and_expired_at"
    t.index ["expired_at"], name: "index_possible_trans_on_expired_at"
    t.index ["idempotency_key"], name: "index_possible_trans_on_idempotency_key", unique: true
    t.index ["occurred_at"], name: "index_possible_trans_on_occurred_at"
    t.index ["prediction_item_id"], name: "index_possible_trans_on_prediction_item_id"
    t.index ["subaccount_id"], name: "index_possible_trans_on_subaccount_id"
    t.index ["transfer_id"], name: "index_possible_trans_on_transfer_id"
  end

  create_table "prediction_feedbacks", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "prediction_item_id", null: false
    t.integer "possible_tran_id"
    t.jsonb "response"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "reviewed_at", precision: nil
    t.string "notes"
    t.index ["prediction_item_id"], name: "index_prediction_feedbacks_on_prediction_item_id"
    t.index ["user_id"], name: "index_prediction_feedbacks_on_user_id"
  end

  create_table "prediction_items", force: :cascade do |t|
    t.integer "source_id"
    t.string "source_type"
    t.integer "account_id", null: false
    t.jsonb "meta", default: {}, null: false
    t.string "status", default: "inactive", null: false
    t.integer "confidence_score"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "amount_in_cents", null: false
    t.string "amount_type", null: false
    t.string "code", null: false
    t.datetime "resolved_at", precision: nil
    t.string "resolution"
    t.integer "resolver_id"
    t.string "resolver_type"
    t.index ["account_id"], name: "index_prediction_items_on_account_id"
    t.index ["resolved_at"], name: "index_prediction_items_on_resolved_at"
    t.index ["source_type", "source_id"], name: "index_prediction_items_on_source_type_and_source_id", unique: true
    t.index ["status"], name: "index_prediction_items_on_status"
  end

  create_table "product_test_assignments", force: :cascade do |t|
    t.string "participant_type", null: false
    t.bigint "participant_id", null: false
    t.bigint "product_test_id", null: false
    t.string "variant", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["participant_type", "participant_id"], name: "index_product_test_assignments_on_participant"
    t.index ["product_test_id", "participant_type", "participant_id"], name: "index_product_test_assignments_on_participant_and_test", unique: true
    t.index ["product_test_id"], name: "index_product_test_assignments_on_product_test_id"
  end

  create_table "product_test_events", force: :cascade do |t|
    t.bigint "product_test_id", null: false
    t.bigint "product_test_assignment_id"
    t.string "variant", null: false
    t.string "event", null: false
    t.jsonb "data", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "participant_type"
    t.bigint "participant_id"
    t.string "interaction"
    t.index ["participant_type", "participant_id"], name: "index_product_test_events_on_participant"
    t.index ["product_test_assignment_id"], name: "index_product_test_events_on_product_test_assignment_id"
    t.index ["product_test_id"], name: "index_product_test_events_on_product_test_id"
  end

  create_table "product_tests", force: :cascade do |t|
    t.string "assignment_method"
    t.date "starts_on"
    t.date "ends_on"
    t.string "name"
    t.string "description"
    t.text "variants", default: [], array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "scope", null: false
    t.index ["name"], name: "index_product_tests_on_name", unique: true
  end

  create_table "profiles", force: :cascade do |t|
    t.integer "user_id", null: false
    t.date "date_of_birth"
    t.string "street_address_1"
    t.string "street_address_2"
    t.string "zipcode"
    t.string "city"
    t.string "state"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "occupation"
    t.string "source_of_income"
    t.string "individual_annual_income"
    t.string "pay_frequency"
    t.binary "ssn"
    t.binary "ssn_key"
    t.binary "ssn_iv"
    t.date "anniversary"
    t.string "citizenship", default: "US", null: false
    t.string "ssn_last_4"
    t.string "mailing_street_address_1"
    t.string "mailing_street_address_2"
    t.string "mailing_city"
    t.string "mailing_state"
    t.string "mailing_zipcode"
    t.string "deprecated_legal_first_name"
    t.string "ssn_token"
    t.datetime "dec_2021_attestation_at", precision: nil
    t.datetime "rdc_jan_2022_attestation_at", precision: nil
    t.datetime "address_updated_at", precision: nil
    t.datetime "june_2022_attested_at", precision: nil
    t.index ["june_2022_attested_at"], name: "index_profiles_on_june_2022_attested_at"
    t.index ["user_id"], name: "index_profiles_on_user_id", unique: true
  end

  create_table "prompt_template_versions", force: :cascade do |t|
    t.text "prompt"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "push_events", force: :cascade do |t|
    t.integer "user_id"
    t.string "event"
    t.string "title"
    t.string "body"
    t.integer "push_rollup_id"
    t.jsonb "meta", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "priority", default: "default"
    t.index ["event"], name: "index_push_events_on_event"
    t.index ["push_rollup_id"], name: "index_push_events_on_push_rollup_id"
    t.index ["user_id"], name: "index_push_events_on_user_id"
  end

  create_table "push_notification_logs", force: :cascade do |t|
    t.jsonb "payload", default: {}, null: false
    t.jsonb "response", default: {}, null: false
    t.string "token", null: false
    t.integer "push_rollup_id"
    t.jsonb "receipt"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "push_rollups", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "event", null: false
    t.string "delivered_title"
    t.string "delivered_body"
    t.jsonb "delivered_meta", default: {}, null: false
    t.datetime "enqueued_at", precision: nil
    t.datetime "delivered_at", precision: nil
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event"], name: "index_push_rollups_on_event"
    t.index ["user_id"], name: "index_push_rollups_on_user_id"
  end

  create_table "quotes", force: :cascade do |t|
    t.string "title", null: false
    t.string "author", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["title"], name: "index_quotes_on_title", unique: true
  end

  create_table "raw_card_events", force: :cascade do |t|
    t.bigint "card_event_id"
    t.jsonb "raw_response"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["card_event_id"], name: "index_raw_card_events_on_card_event_id", unique: true
  end

  create_table "recurring_item_streams", force: :cascade do |t|
    t.string "source_type", null: false
    t.integer "source_id", null: false
    t.string "account_id"
    t.string "stream_id", null: false
    t.text "category", default: [], null: false, array: true
    t.integer "category_id"
    t.string "description", null: false
    t.string "merchant_name", null: false
    t.date "first_date"
    t.date "last_date"
    t.string "frequency"
    t.text "transaction_ids", default: [], null: false, array: true
    t.integer "average_amount_in_cents"
    t.integer "last_amount_in_cents"
    t.boolean "is_active", default: true, null: false
    t.string "status"
    t.string "personal_finance_primary_category"
    t.string "personal_finance_detailed_category"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "promoted_at", precision: nil
    t.datetime "archived_at", precision: nil
    t.integer "result_id"
    t.string "flow", default: "bill", null: false
    t.string "result_type"
    t.integer "bureau_vendor_id"
    t.integer "bureau_vendor_matcher_id"
    t.string "bureau_category"
    t.string "bureau_emoji"
    t.datetime "bureau_enriched_at"
    t.index ["archived_at"], name: "index_recurring_item_streams_on_archived_at"
    t.index ["flow"], name: "index_recurring_item_streams_on_flow"
    t.index ["promoted_at"], name: "index_recurring_item_streams_on_promoted_at"
    t.index ["result_id", "result_type"], name: "index_recurring_item_streams_on_result_id_and_result_type"
    t.index ["source_type", "source_id"], name: "index_recurring_item_streams_on_source_type_and_source_id"
    t.index ["stream_id"], name: "index_recurring_item_streams_on_stream_id", unique: true
  end

  create_table "recurring_transfers", force: :cascade do |t|
    t.string "frequency", null: false
    t.integer "amount_in_cents", null: false
    t.integer "from_id", null: false
    t.string "from_type", null: false
    t.integer "to_id", null: false
    t.string "to_type", null: false
    t.integer "day_one"
    t.integer "day_two"
    t.integer "month_one"
    t.integer "month_two"
    t.integer "creator_id", null: false
    t.datetime "deleted_at", precision: nil
    t.integer "deleted_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "starts_at", precision: nil, null: false
    t.integer "account_id"
    t.string "provider"
    t.string "limit_type"
    t.index ["account_id"], name: "index_recurring_transfers_on_account_id"
    t.index ["creator_id"], name: "index_recurring_transfers_on_creator_id"
    t.index ["frequency"], name: "index_recurring_transfers_on_frequency"
    t.index ["from_id", "from_type"], name: "index_recurring_transfers_on_from_id_and_from_type"
    t.index ["provider"], name: "index_recurring_transfers_on_provider"
    t.index ["to_id", "to_type"], name: "index_recurring_transfers_on_to_id_and_to_type"
  end

  create_table "referral_links", force: :cascade do |t|
    t.integer "referral_offer_id", null: false
    t.integer "owner_id", null: false
    t.string "owner_type", null: false
    t.string "slug", null: false
    t.datetime "deactivated_at", precision: nil
    t.datetime "flagged_at", precision: nil
    t.string "flag_level"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "snooze_until", precision: nil
    t.datetime "last_snoozed_at", precision: nil
    t.datetime "previously_flagged_at", precision: nil
    t.string "admin_note"
    t.integer "team_id"
    t.datetime "consumed_at", precision: nil
    t.integer "max_conversion_count"
    t.index ["consumed_at", "deactivated_at"], name: "index_referral_links_on_consumed_at_and_deactivated_at"
    t.index ["deactivated_at"], name: "index_referral_links_on_deactivated_at"
    t.index ["flagged_at"], name: "index_referral_links_on_flagged_at"
    t.index ["owner_id", "owner_type", "deactivated_at"], name: "by_deactivated_for_owner_idx"
    t.index ["owner_id", "owner_type"], name: "index_referral_links_on_owner_id_and_owner_type"
    t.index ["owner_id", "team_id"], name: "index_referral_links_on_owner_id_and_team_id", unique: true, where: "(team_id IS NOT NULL)"
    t.index ["referral_offer_id"], name: "index_referral_links_on_referral_offer_id"
    t.index ["slug"], name: "index_referral_links_on_slug", unique: true
  end

  create_table "referral_logs", force: :cascade do |t|
    t.string "token", null: false
    t.string "ip_address"
    t.string "os"
    t.integer "referral_link_id", null: false
    t.integer "referred_user_id"
    t.integer "referred_account_id"
    t.datetime "converted_at", precision: nil
    t.datetime "converted_full_at", precision: nil
    t.datetime "invalidated_at", precision: nil
    t.string "invalidated_reason"
    t.datetime "expired_at", precision: nil
    t.string "expired_reason"
    t.date "process_on"
    t.datetime "processed_at", precision: nil
    t.datetime "flagged_at", precision: nil
    t.string "flag_level"
    t.datetime "previously_flagged_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.integer "referred_payout_transaction_id"
    t.integer "referrer_payout_transaction_id"
    t.integer "referrer_payout_in_cents"
    t.integer "referred_payout_in_cents"
    t.integer "actual_referrer_payout_in_cents"
    t.integer "referrer_payout_cap_utilization"
    t.string "referred_payout_code"
    t.string "referrer_payout_code"
    t.index ["expired_at", "converted_at", "converted_full_at"], name: "partially_converted_index"
    t.index ["expired_at", "referred_user_id"], name: "index_referral_logs_on_expired_at_and_referred_user_id"
    t.index ["flagged_at"], name: "index_referral_logs_on_flagged_at"
    t.index ["invalidated_at", "expired_at", "converted_full_at", "processed_at", "process_on"], name: "for_processing_on_index"
    t.index ["invalidated_at"], name: "index_referral_logs_on_invalidated_at"
    t.index ["process_on", "processed_at"], name: "index_referral_logs_on_process_on_and_processed_at"
    t.index ["referral_link_id"], name: "index_referral_logs_on_referral_link_id"
    t.index ["referred_user_id"], name: "index_referral_logs_on_referred_user_id"
    t.index ["token", "expired_at"], name: "index_referral_logs_on_token_and_expired_at"
    t.index ["token", "ip_address", "os"], name: "index_referral_logs_on_token_and_ip_address_and_os"
    t.index ["token"], name: "index_referral_logs_on_token"
  end

  create_table "referral_offers", force: :cascade do |t|
    t.string "name", null: false
    t.integer "referrer_payout_in_cents", default: 0, null: false
    t.integer "referred_payout_in_cents", default: 0, null: false
    t.integer "max_referrer_payout_in_cents", default: 0, null: false
    t.string "conversion_trigger", default: "account_approved", null: false
    t.string "payout_trigger", default: "first_direct_deposit", null: false
    t.integer "day_limit_from_impression_to_conversion_trigger", default: 30, null: false
    t.integer "day_limit_from_conversion_to_payout", default: 60, null: false
    t.string "fraud_risk", default: "user", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "max_conversion_count"
    t.string "card_title"
    t.string "card_image_url"
    t.string "card_description_template"
    t.string "card_cta_copy"
    t.string "card_text_color"
    t.string "card_background_color"
    t.string "code", default: "unset", null: false
  end

  create_table "relationships", force: :cascade do |t|
    t.text "user_ids", default: [], array: true
    t.datetime "active_at", precision: nil
    t.datetime "ended_at", precision: nil
    t.integer "primary_user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status"
    t.text "gin_user_ids", default: [], array: true
    t.index ["gin_user_ids"], name: "index_relationships_on_gin_user_ids", using: :gin
  end

  create_table "reports", force: :cascade do |t|
    t.integer "requester_id", null: false
    t.string "name"
    t.string "requester_type"
    t.datetime "processed_at", precision: nil
    t.string "output_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "generation_date", precision: nil
    t.date "start_date"
    t.date "end_date"
    t.jsonb "params", default: {}, null: false
    t.boolean "notify_requester", default: true
    t.index ["generation_date"], name: "index_reports_on_generation_date"
    t.index ["name"], name: "index_reports_on_name"
    t.index ["requester_type", "requester_id"], name: "index_reports_on_requester_type_and_requester_id"
  end

  create_table "revenue_data", force: :cascade do |t|
    t.date "reporting_month", null: false
    t.integer "processing_volume_in_cents"
    t.integer "gross_interchange_in_cents"
    t.integer "net_interchange_in_cents"
    t.integer "zeta_interchange_in_cents"
    t.integer "interest_in_cents"
    t.integer "offers_affiliate_revenue_in_cents"
    t.integer "offers_conversion_count"
    t.integer "offers_payout_price_in_cents"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "paid_ad_spend_in_cents"
    t.index ["reporting_month"], name: "index_revenue_data_on_reporting_month"
  end

  create_table "risk_data", force: :cascade do |t|
    t.integer "source_id", null: false
    t.string "source_type", null: false
    t.jsonb "result", default: {}, null: false
    t.string "system", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source_id", "source_type"], name: "index_risk_data_on_source_id_and_source_type"
  end

  create_table "rules", force: :cascade do |t|
    t.text "account_ids", default: [], array: true
    t.integer "creator_id", null: false
    t.integer "source_id"
    t.string "source_type"
    t.datetime "deleted_at", precision: nil
    t.string "name_criteria", null: false
    t.string "name_match_type", default: "regexp", null: false
    t.string "rule_type", null: false
    t.jsonb "effect", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_ids"], name: "index_rules_on_account_ids", using: :gin
    t.index ["creator_id"], name: "index_rules_on_creator_id"
    t.index ["deleted_at"], name: "index_rules_on_deleted_at"
    t.index ["rule_type"], name: "index_rules_on_rule_type"
    t.index ["source_type", "source_id"], name: "index_rules_on_source_type_and_source_id"
  end

  create_table "screening_data", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "code", null: false
    t.string "level", null: false
    t.text "reason_codes", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "code", "level"], name: "index_screening_data_on_user_id_and_code_and_level", unique: true
    t.index ["user_id"], name: "index_screening_data_on_user_id"
  end

  create_table "sms_logs", force: :cascade do |t|
    t.integer "recipient_id", null: false
    t.string "phone_number", null: false
    t.string "message", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipient_id"], name: "index_sms_logs_on_recipient_id"
  end

  create_table "source_access_tokens", force: :cascade do |t|
    t.string "token", null: false
    t.string "client_id", null: false
    t.datetime "added_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active"
    t.boolean "needs_deleted"
    t.datetime "deleted_at", precision: nil
    t.string "source_type"
    t.integer "source_id"
    t.index ["token"], name: "index_source_access_tokens_on_token", unique: true
  end

  create_table "statements", force: :cascade do |t|
    t.string "url", null: false
    t.integer "account_id", null: false
    t.string "scope", null: false
    t.date "date", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "processed_notifications_at", precision: nil
    t.string "access_token"
    t.string "original_url"
    t.string "name"
    t.string "external_url"
    t.index ["access_token"], name: "index_statements_on_access_token"
    t.index ["account_id", "date", "scope"], name: "index_statements_on_account_id_and_date_and_scope", unique: true
  end

  create_table "status_change_logs", force: :cascade do |t|
    t.string "current_status", null: false
    t.string "previous_status", null: false
    t.integer "conversation_id", null: false
    t.integer "previous_status_duration", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["previous_status"], name: "index_status_change_logs_on_previous_status"
  end

  create_table "subaccount_user_preferences", force: :cascade do |t|
    t.integer "subaccount_id", null: false
    t.integer "user_id", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["subaccount_id", "position"], name: "index_subaccount_user_preferences_on_subaccount_id_and_position"
    t.index ["subaccount_id", "user_id"], name: "index_subaccount_user_preferences_on_subaccount_id_and_user_id", unique: true
  end

  create_table "subaccounts", force: :cascade do |t|
    t.string "purpose", null: false
    t.string "nickname", null: false
    t.integer "target_amount_in_cents"
    t.date "target_date"
    t.integer "creator_id", null: false
    t.datetime "archived_at", precision: nil
    t.integer "archiver_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "completed_at", precision: nil
    t.datetime "funded_quarter_at", precision: nil
    t.datetime "funded_half_at", precision: nil
    t.datetime "funded_three_quarters_at", precision: nil
    t.datetime "funded_full_at", precision: nil
    t.string "emoji"
    t.integer "account_id", null: false
    t.string "type"
    t.integer "balance_in_cents_at_close"
    t.integer "balance_in_cents", default: 0
    t.datetime "soft_archived_at", precision: nil
    t.boolean "autosave_after_completed", default: false
    t.boolean "skip_milestone_notifications", default: false
    t.bigint "bill_id"
    t.index ["account_id"], name: "index_subaccounts_on_account_id"
    t.index ["archived_at"], name: "index_subaccounts_on_archived_at"
    t.index ["bill_id"], name: "index_subaccounts_on_bill_id"
    t.index ["completed_at"], name: "index_subaccounts_on_completed_at"
    t.index ["soft_archived_at"], name: "index_subaccounts_on_soft_archived_at"
    t.index ["target_date"], name: "index_subaccounts_on_target_date"
  end

  create_table "subscription_invoices", force: :cascade do |t|
    t.integer "subscription_id"
    t.integer "amount_in_cents"
    t.date "date_of_billing"
    t.datetime "billing_completed_at"
    t.string "status"
    t.integer "account_id"
    t.datetime "billing_canceled_at"
    t.string "billing_cancelation_reason"
    t.datetime "refunded_at"
    t.integer "refunder_id"
    t.string "refund_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "error_message"
    t.date "original_date_of_billing"
    t.index ["account_id"], name: "index_subscription_invoices_on_account_id"
    t.index ["date_of_billing"], name: "index_subscription_invoices_on_date_of_billing"
    t.index ["status"], name: "index_subscription_invoices_on_status"
    t.index ["subscription_id", "date_of_billing"], name: "uniq_invoice_dates", unique: true
    t.index ["subscription_id"], name: "index_subscription_invoices_on_subscription_id"
  end

  create_table "subscription_plans", force: :cascade do |t|
    t.string "name", null: false
    t.string "code", null: false
    t.integer "amount_in_cents", null: false
    t.string "frequency", null: false
    t.boolean "active", default: true, null: false
    t.integer "team_limit", default: 1, null: false
    t.integer "free_trial_quantity", default: 0, null: false
    t.string "free_trial_type", default: "months", null: false
    t.boolean "ui_exposed", default: false, null: false
    t.boolean "refund_proration_on_cancelation", default: false, null: false
    t.text "eligible_team_types", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_limit", default: 1, null: false
    t.integer "member_limit", default: 1, null: false
    t.index ["active"], name: "index_subscription_plans_on_active"
    t.index ["code"], name: "index_subscription_plans_on_code"
    t.index ["eligible_team_types"], name: "index_subscription_plans_on_eligible_team_types", using: :gin
    t.index ["ui_exposed"], name: "index_subscription_plans_on_ui_exposed"
  end

  create_table "subscription_teams", force: :cascade do |t|
    t.integer "team_id"
    t.integer "subscription_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["team_id", "subscription_id"], name: "index_subscription_teams_on_team_id_and_subscription_id", unique: true
  end

  create_table "subscriptions", force: :cascade do |t|
    t.integer "billing_account_id"
    t.integer "amount_in_cents"
    t.date "free_trial_ends_on"
    t.date "first_billing_date"
    t.datetime "canceled_at"
    t.string "canceler_type"
    t.integer "canceler_id"
    t.string "status"
    t.string "cancelation_code"
    t.date "deactivate_features_on"
    t.datetime "deactivated_features_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "subscription_plan_id", null: false
    t.string "subscriber_type"
    t.integer "subscriber_id"
    t.date "original_first_billing_date"
    t.date "original_free_trial_ends_on"
    t.datetime "force_billed_at"
    t.integer "force_billed_by_user_id"
    t.integer "creator_id"
    t.index ["billing_account_id"], name: "index_subscriptions_on_billing_account_id"
    t.index ["status"], name: "index_subscriptions_on_status"
    t.index ["subscriber_type", "subscriber_id"], name: "index_subscriptions_on_subscriber_type_and_subscriber_id"
  end

  create_table "survey_responses", force: :cascade do |t|
    t.bigint "user_id"
    t.boolean "dismissed", default: false
    t.string "survey_version", null: false
    t.jsonb "results"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_survey_responses_on_user_id"
  end

  create_table "system_features", force: :cascade do |t|
    t.string "feature"
    t.string "value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["feature"], name: "index_system_features_on_feature"
  end

  create_table "system_logs", force: :cascade do |t|
    t.string "event", null: false
    t.bigint "source_id"
    t.string "source_type"
    t.string "message"
    t.jsonb "data", default: {}, null: false
    t.string "context", default: "info", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "creator_id"
    t.string "creator_type"
    t.index ["context"], name: "index_system_logs_on_context"
    t.index ["creator_id", "creator_type"], name: "index_system_logs_on_creator_id_and_creator_type"
    t.index ["event"], name: "index_system_logs_on_event"
    t.index ["source_id", "source_type"], name: "index_system_logs_on_source_id_and_source_type"
  end

  create_table "tax_documents", force: :cascade do |t|
    t.integer "year", null: false
    t.integer "account_id", null: false
    t.string "document_type", default: "1099", null: false
    t.string "external_id"
    t.string "external_status"
    t.datetime "requested_at"
    t.datetime "ready_at"
    t.datetime "deleted_at"
    t.boolean "is_correction", default: false, null: false
    t.integer "original_tax_document_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "rehosted_at"
    t.integer "statement_id"
    t.index ["account_id", "year"], name: "index_tax_documents_on_account_id_and_year"
  end

  create_table "tax_filings", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "year", null: false
    t.string "status", default: "NOT_STARTED"
    t.string "filing_type"
    t.string "state_return_status"
    t.string "federal_return_status"
    t.date "last_federal_submission_date"
    t.date "last_state_submission_date"
    t.string "state_filed_in"
    t.datetime "filing_started_at", precision: nil
    t.datetime "filing_submitted_at", precision: nil
    t.datetime "filing_completed_at", precision: nil
    t.datetime "filing_cancelled_at", precision: nil
    t.bigint "parent_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "raw_data", default: {}, null: false
    t.datetime "billed_at", precision: nil
    t.string "billing_status"
    t.integer "federal_tax_liability"
    t.integer "state_tax_liability"
    t.boolean "only_filing_federal"
    t.datetime "last_data_update_at", precision: nil
    t.boolean "user_touched", default: false, null: false
    t.string "april_model_id"
    t.datetime "next_update_at", precision: nil
    t.integer "estimator_amount_in_cents"
    t.datetime "estimator_updated_at"
    t.string "estimator_status", default: "NOT_STARTED", null: false
    t.index ["billing_status"], name: "index_tax_filings_on_billing_status"
    t.index ["last_data_update_at"], name: "index_tax_filings_on_last_data_update_at"
    t.index ["parent_id"], name: "index_tax_filings_on_parent_id"
    t.index ["status"], name: "index_tax_filings_on_status"
    t.index ["user_id", "year"], name: "index_tax_filings_on_user_id_and_year", unique: true
    t.index ["user_id"], name: "index_tax_filings_on_user_id"
    t.index ["year"], name: "index_tax_filings_on_year"
  end

  create_table "team_memberships", force: :cascade do |t|
    t.string "role", null: false
    t.bigint "user_id"
    t.bigint "team_id"
    t.boolean "push_balance_updates", default: true, null: false
    t.boolean "push_new_charges", default: true, null: false
    t.boolean "push_partner_alerts", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "balance_preference", default: "balance", null: false
    t.index ["team_id"], name: "index_team_memberships_on_team_id"
    t.index ["user_id", "team_id"], name: "index_team_memberships_on_user_id_and_team_id", unique: true
    t.index ["user_id"], name: "index_team_memberships_on_user_id"
  end

  create_table "teams", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "creator_id"
    t.boolean "feature_limited", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "archived_at", precision: nil
    t.integer "archiver_id"
    t.string "archiver_type"
    t.integer "feature_adoption_level", default: 0, null: false
    t.integer "household_id"
    t.index ["archived_at"], name: "index_teams_on_archived_at"
    t.index ["creator_id"], name: "index_teams_on_creator_id"
    t.index ["household_id"], name: "index_teams_on_household_id"
  end

  create_table "traces", force: :cascade do |t|
    t.string "trace_id", null: false
    t.boolean "atm_transaction", default: false, null: false
    t.boolean "card_present", default: false, null: false
    t.datetime "clearance_processed_at"
    t.boolean "decline", default: false, null: false
    t.boolean "fee_applies", default: false, null: false
    t.datetime "fee_processed_at"
    t.boolean "foreign_transaction", default: false, null: false
    t.boolean "out_of_network_atm", default: false, null: false
    t.string "source_type"
    t.bigint "source_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "ecommerce", default: false
    t.boolean "pin_present", default: false
    t.boolean "force_skip_fees", default: false, null: false
    t.integer "fraud_risk_score"
    t.string "network"
    t.string "eligible_fee_type"
    t.integer "atm_network_fee_in_cents"
    t.datetime "credit_processed_at"
    t.bigint "account_id"
    t.index ["account_id"], name: "index_traces_on_account_id"
    t.index ["atm_transaction"], name: "index_traces_on_atm_transaction"
    t.index ["card_present"], name: "index_traces_on_card_present"
    t.index ["decline"], name: "index_traces_on_decline"
    t.index ["fee_applies"], name: "index_traces_on_fee_applies"
    t.index ["fee_processed_at"], name: "index_traces_on_fee_processed_at"
    t.index ["foreign_transaction"], name: "index_traces_on_foreign_transaction"
    t.index ["out_of_network_atm"], name: "index_traces_on_out_of_network_atm"
    t.index ["source_type", "source_id"], name: "index_traces_on_source"
    t.index ["trace_id"], name: "index_traces_on_trace_id", unique: true
  end

  create_table "tran_events", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "trace_id"
    t.date "date", null: false
    t.datetime "extended_timestamp", precision: nil
    t.integer "account_balance_in_cents"
    t.integer "amount_in_cents", null: false
    t.string "check_number"
    t.string "desc"
    t.string "fingerprint"
    t.string "summary"
    t.string "ach_id"
    t.string "book_id"
    t.string "billpay_payment_id"
    t.string "check_id"
    t.string "external_type", null: false
    t.string "wire_id"
    t.string "external_id", null: false
    t.string "type_source"
    t.integer "tran_id"
    t.text "related_transfer_ids", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "processed_at", precision: nil
    t.datetime "sardine_synced_at", precision: nil
    t.string "chargeback_type"
    t.index ["account_id"], name: "index_tran_events_on_account_id"
    t.index ["check_id"], name: "index_tran_events_on_check_id"
    t.index ["external_id"], name: "index_tran_events_on_external_id", unique: true
    t.index ["trace_id"], name: "index_tran_events_on_trace_id"
    t.index ["tran_id"], name: "index_tran_events_on_tran_id"
  end

  create_table "trans", force: :cascade do |t|
    t.integer "account_id", null: false
    t.datetime "occurred_at", precision: nil
    t.bigint "amount_in_cents", null: false
    t.string "name", null: false
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "pending", default: false
    t.string "tp_id"
    t.string "fingerprint"
    t.string "tp_ach_id"
    t.integer "transfer_id"
    t.bigint "account_balance_in_cents"
    t.string "tp_wire_id"
    t.string "tp_check_id"
    t.string "check_number"
    t.string "tp_type", default: "purchase", null: false
    t.string "wire"
    t.integer "subaccount_id"
    t.datetime "processed_data_at", precision: nil
    t.datetime "processed_notifications_at", precision: nil
    t.string "code", default: "other"
    t.date "display_date"
    t.integer "check_deposit_id"
    t.string "original_category", default: "other expense", null: false
    t.string "original_name"
    t.integer "vendor_matcher_id"
    t.datetime "merchant_hold_expires_at", precision: nil
    t.integer "category_id"
    t.integer "category_editor_id"
    t.integer "name_editor_id"
    t.string "tp_billpay_payment_id"
    t.integer "bill_payment_id"
    t.string "original_description"
    t.boolean "direct_deposit", default: false, null: false
    t.string "type_source"
    t.integer "spend_from_editor_id"
    t.string "tp_book_id"
    t.integer "parent_id"
    t.datetime "hold_released_at", precision: nil
    t.date "release_hold_on"
    t.datetime "archived_at", precision: nil
    t.string "archived_reason"
    t.string "external_trace_id"
    t.string "extended_timestamp"
    t.text "related_transfer_ids", default: [], null: false, array: true
    t.integer "card_event_id"
    t.bigint "owner_id"
    t.string "recurring_transfer_frequency"
    t.datetime "clearance_processed_at", precision: nil
    t.datetime "bank_timestamp", precision: nil
    t.boolean "interest", default: false, null: false
    t.string "tp_issued_check_id"
    t.string "merchant_location"
    t.bigint "card_id"
    t.jsonb "status_timeline", default: [], null: false
    t.string "tp_card_id"
    t.boolean "zeta_ownership", default: false, null: false
    t.boolean "name_is_stable", default: false
    t.boolean "network_recurring_flagged", default: false, null: false
    t.integer "recurring_item_stream_id"
    t.boolean "refund", default: false, null: false
    t.string "processed_name"
    t.string "chargeback_type"
    t.integer "related_automation_instance_id"
    t.integer "incoming_ach_datum_id"
    t.datetime "scheduled_settlement_at"
    t.string "owner_type"
    t.boolean "has_notes", default: false, null: false
    t.integer "envelope_amount_in_cents", default: 0, null: false
    t.integer "bureau_vendor_id"
    t.boolean "fee", default: false, null: false
    t.index ["account_id"], name: "index_trans_on_account_id"
    t.index ["archived_at"], name: "index_trans_on_archived_at"
    t.index ["bank_timestamp"], name: "index_trans_on_bank_timestamp"
    t.index ["bill_payment_id"], name: "index_trans_on_bill_payment_id"
    t.index ["card_id"], name: "index_trans_on_card_id"
    t.index ["category_id"], name: "index_trans_on_category_id"
    t.index ["check_deposit_id"], name: "index_trans_on_check_deposit_id"
    t.index ["code"], name: "index_trans_on_code"
    t.index ["direct_deposit"], name: "index_trans_on_direct_deposit"
    t.index ["display_date", "created_at"], name: "index_trans_on_display_date_and_created_at"
    t.index ["display_date"], name: "index_trans_on_display_date"
    t.index ["external_trace_id"], name: "index_trans_on_external_trace_id", unique: true
    t.index ["has_notes"], name: "index_trans_on_has_notes"
    t.index ["incoming_ach_datum_id"], name: "index_trans_on_incoming_ach_datum_id"
    t.index ["interest"], name: "index_trans_on_interest"
    t.index ["occurred_at"], name: "index_trans_on_occurred_at"
    t.index ["owner_id", "owner_type"], name: "index_trans_on_owner_id_and_owner_type"
    t.index ["parent_id"], name: "index_trans_on_parent_id"
    t.index ["pending"], name: "index_trans_on_pending"
    t.index ["processed_data_at"], name: "index_trans_on_processed_data_at"
    t.index ["processed_notifications_at"], name: "index_trans_on_processed_notifications_at"
    t.index ["recurring_item_stream_id"], name: "index_trans_on_recurring_item_stream_id"
    t.index ["release_hold_on"], name: "index_trans_on_release_hold_on"
    t.index ["scheduled_settlement_at"], name: "index_trans_on_scheduled_settlement_at"
    t.index ["subaccount_id"], name: "index_trans_on_subaccount_id"
    t.index ["tp_book_id"], name: "index_trans_on_tp_book_id"
    t.index ["tp_id"], name: "index_trans_on_tp_id", unique: true
    t.index ["tp_type"], name: "index_trans_on_tp_type"
    t.index ["transfer_id"], name: "index_trans_on_transfer_id"
    t.index ["type_source"], name: "index_trans_on_type_source"
    t.index ["vendor_matcher_id"], name: "index_trans_on_vendor_matcher_id"
  end

  create_table "transaction_rules", force: :cascade do |t|
    t.bigint "rule_id"
    t.bigint "tran_id"
    t.datetime "deleted_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted_at"], name: "index_transaction_rules_on_deleted_at"
    t.index ["rule_id", "tran_id"], name: "index_transaction_rules_on_rule_id_and_tran_id", unique: true
    t.index ["rule_id"], name: "index_transaction_rules_on_rule_id"
    t.index ["tran_id"], name: "index_transaction_rules_on_tran_id"
  end

  create_table "transfer_digests", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "process_date", null: false
    t.datetime "delivered_at", precision: nil
    t.text "obj_ids", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "process_date"], name: "index_transfer_digests_on_user_id_and_process_date", unique: true
    t.index ["user_id"], name: "index_transfer_digests_on_user_id"
  end

  create_table "transfers", force: :cascade do |t|
    t.integer "from_id", null: false
    t.string "from_type", null: false
    t.integer "to_id", null: false
    t.string "to_type", null: false
    t.integer "amount_in_cents", null: false
    t.string "service", null: false
    t.datetime "processed_at", precision: nil
    t.string "status", default: "hold", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "recurring_transfer_id"
    t.integer "creator_id", null: false
    t.string "creator_type", null: false
    t.string "tp_id"
    t.datetime "canceled_at", precision: nil
    t.boolean "canceled_by_user", default: false
    t.string "tp_error"
    t.boolean "process_now", default: false, null: false
    t.date "effective_date"
    t.date "completion_estimate"
    t.string "error_message"
    t.datetime "transaction_appeared_at", precision: nil
    t.string "context", default: "transfer", null: false
    t.datetime "counterparty_notified_at", precision: nil
    t.text "notes"
    t.string "idempotency_key", null: false
    t.date "process_on"
    t.integer "account_id"
    t.string "provider", null: false
    t.integer "source_ownership_overrider_id"
    t.string "source_ownership_overrider_type"
    t.string "source_type"
    t.integer "source_id"
    t.boolean "bypass_ach_limit", default: false, null: false
    t.integer "batch_tracker_id"
    t.string "limit_type"
    t.integer "approved_by_id"
    t.text "wire_approval_reason"
    t.integer "root_adjustment_id"
    t.string "check_number"
    t.datetime "cleared_at", precision: nil
    t.boolean "require_balance_check", default: false, null: false
    t.string "fraud_risk_status"
    t.integer "from_balance_in_cents_at_processing"
    t.string "memo"
    t.boolean "bypass_account_locked", default: false
    t.datetime "reminder_sent_at", precision: nil
    t.string "cancelation_code"
    t.boolean "is_account_funding_transfer", default: false, null: false
    t.boolean "retry_on_cancel", default: false, null: false
    t.integer "original_transfer_id"
    t.boolean "include_full_available_account_balance"
    t.integer "zeta_payee_id"
    t.datetime "scheduled_settlement"
    t.boolean "is_bill_reserve_funding_transfer", default: false, null: false
    t.index ["account_id"], name: "index_transfers_on_account_id"
    t.index ["canceled_at"], name: "index_transfers_on_canceled_at"
    t.index ["context"], name: "index_transfers_on_context"
    t.index ["counterparty_notified_at"], name: "index_transfers_on_counterparty_notified_at"
    t.index ["creator_id", "creator_type"], name: "index_transfers_on_creator_id_and_creator_type"
    t.index ["fraud_risk_status"], name: "index_transfers_on_fraud_risk_status"
    t.index ["from_id", "from_type"], name: "index_transfers_on_from_id_and_from_type"
    t.index ["idempotency_key"], name: "index_transfers_on_idempotency_key", unique: true
    t.index ["limit_type"], name: "index_transfers_on_limit_type"
    t.index ["original_transfer_id"], name: "index_transfers_on_original_transfer_id", unique: true
    t.index ["process_on"], name: "index_transfers_on_process_on"
    t.index ["processed_at"], name: "index_transfers_on_processed_at"
    t.index ["provider"], name: "index_transfers_on_provider"
    t.index ["recurring_transfer_id"], name: "index_transfers_on_recurring_transfer_id"
    t.index ["root_adjustment_id"], name: "index_transfers_on_root_adjustment_id", unique: true
    t.index ["source_type", "source_id"], name: "index_transfers_on_source_type_and_source_id"
    t.index ["status"], name: "index_transfers_on_status"
    t.index ["to_id", "to_type"], name: "index_transfers_on_to_id_and_to_type"
    t.index ["tp_id"], name: "index_transfers_on_tp_id"
    t.index ["transaction_appeared_at"], name: "index_transfers_on_transaction_appeared_at"
  end

  create_table "user_complaints", force: :cascade do |t|
    t.integer "cx_complaint_id", null: false
    t.integer "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cx_complaint_id"], name: "index_user_complaints_on_cx_complaint_id"
    t.index ["user_id"], name: "index_user_complaints_on_user_id"
  end

  create_table "user_conversations", force: :cascade do |t|
    t.integer "conversation_id"
    t.integer "user_id"
    t.datetime "deleted_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["conversation_id"], name: "index_user_conversations_on_conversation_id"
    t.index ["user_id"], name: "index_user_conversations_on_user_id"
  end

  create_table "user_risk_scores", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "phone_number_score", default: 0, null: false
    t.integer "id_analytics_score", default: 0, null: false
    t.integer "socure_30_score", default: 0, null: false
    t.integer "reason_code_score", default: 0, null: false
    t.integer "sardine_user_score", default: 0, null: false
    t.integer "dispute_count", default: 0, null: false
    t.integer "total", default: 0, null: false
    t.jsonb "raw", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "email_score"
    t.string "risk", default: "high", null: false
    t.boolean "has_kyc_data", default: false, null: false
    t.integer "account_age_score", default: 0, null: false
    t.boolean "phone_match", default: false, null: false
    t.boolean "email_match", default: false, null: false
    t.datetime "oldest_account_created_at", precision: nil
    t.integer "id_analytics_id_score"
    t.decimal "socure_raw_score", precision: 5, scale: 5
    t.text "socure_reasons", default: [], null: false, array: true
    t.text "id_analytics_reasons", default: [], null: false, array: true
    t.string "sardine_user_risk"
    t.index ["has_kyc_data"], name: "index_user_risk_scores_on_has_kyc_data"
    t.index ["risk"], name: "index_user_risk_scores_on_risk"
    t.index ["total"], name: "index_user_risk_scores_on_total"
    t.index ["user_id"], name: "index_user_risk_scores_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.integer "pfm_user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "pending_partner_first_name"
    t.string "pending_partner_last_name"
    t.string "pending_relationship_status"
    t.string "user_type", default: "primary", null: false
    t.datetime "completed_onboarding_at", precision: nil
    t.string "team_name"
    t.integer "reset_password_code"
    t.integer "verification_code"
    t.datetime "verified_at", precision: nil
    t.text "seen_ftes", default: [], array: true
    t.string "archived_tp_id"
    t.string "onboarding_status"
    t.datetime "sent_love_note_at", precision: nil
    t.string "archived_tp_person_id"
    t.boolean "demo", default: false, null: false
    t.date "pending_partner_date_of_birth"
    t.integer "concierge_id"
    t.datetime "locked_at", precision: nil
    t.string "locked_by_type"
    t.integer "locked_by_id"
    t.text "deprecated_features", default: [], array: true
    t.integer "cohort_id"
    t.integer "last_seen_content_update_id"
    t.integer "last_app_version"
    t.string "ivr_key_1"
    t.string "ivr_key_2"
    t.datetime "rotate_ivr_keys_at", precision: nil
    t.jsonb "previously_recorded_tp_ids", default: {}, null: false
    t.jsonb "preferences", default: {}, null: false
    t.string "timezone"
    t.integer "failed_login_count", default: 0
    t.datetime "first_recent_failed_login_at", precision: nil
    t.datetime "login_locked_at", precision: nil
    t.string "two_factor_code"
    t.datetime "two_factor_code_issued_at", precision: nil
    t.integer "failed_two_factor_code_count", default: 0
    t.string "last_ip"
    t.datetime "fraud_synced_at", precision: nil
    t.datetime "first_name_updated_at", precision: nil
    t.datetime "store_review_prompted_at", precision: nil
    t.string "cached_global_id"
    t.datetime "kyc_application_denied_at", precision: nil
    t.boolean "is_cab", default: false, null: false
    t.string "email"
    t.string "first_name"
    t.string "last_name"
    t.string "identity_id"
    t.string "phone_number"
    t.string "legal_first_name"
    t.integer "active_card_limit_override"
    t.string "astra_user_intent_id"
    t.string "astra_user_intent_status"
    t.string "astra_access_token"
    t.string "astra_refresh_token"
    t.datetime "astra_access_token_expires_at"
    t.datetime "astra_refresh_token_expires_at"
    t.text "astra_rejection_reasons", default: [], null: false, array: true
    t.string "astra_id"
    t.string "plaid_user_token"
    t.string "plaid_user_id"
    t.datetime "shutdown_notified_at"
    t.string "shutdown_notifier_type"
    t.datetime "second_shutdown_notified_at"
    t.index ["archived_tp_id"], name: "index_users_on_archived_tp_id"
    t.index ["archived_tp_person_id"], name: "index_users_on_archived_tp_person_id"
    t.index ["astra_id"], name: "index_users_on_astra_id", unique: true
    t.index ["astra_refresh_token_expires_at"], name: "index_users_on_astra_refresh_token_expires_at"
    t.index ["cached_global_id"], name: "index_users_on_cached_global_id"
    t.index ["cohort_id"], name: "index_users_on_cohort_id"
    t.index ["concierge_id"], name: "index_users_on_concierge_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["fraud_synced_at"], name: "index_users_on_fraud_synced_at"
    t.index ["identity_id"], name: "index_users_on_identity_id", unique: true
    t.index ["ivr_key_1"], name: "index_users_on_ivr_key_1"
    t.index ["ivr_key_2"], name: "index_users_on_ivr_key_2"
    t.index ["locked_at"], name: "index_users_on_locked_at"
    t.index ["pfm_user_id"], name: "index_users_on_pfm_user_id", unique: true
    t.index ["verified_at"], name: "index_users_on_verified_at"
  end

  create_table "versions", force: :cascade do |t|
    t.string "item_type", null: false
    t.bigint "item_id", null: false
    t.string "event", null: false
    t.string "whodunnit"
    t.text "object"
    t.datetime "created_at", precision: nil
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  create_table "waitlist_signups", force: :cascade do |t|
    t.integer "creator_id"
    t.integer "waitlist_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "member_type", null: false
    t.integer "member_id", null: false
    t.jsonb "metadata", default: {}, null: false
    t.index ["member_id", "member_type", "waitlist_id"], name: "member_waitlist_idx", unique: true
    t.index ["member_type", "member_id"], name: "index_waitlist_signups_on_member"
  end

  create_table "waitlists", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_waitlists_on_name"
  end

  create_table "webhook_messages", force: :cascade do |t|
    t.integer "api_client_id", null: false
    t.string "message", null: false
    t.jsonb "data", default: {}, null: false
    t.datetime "processed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "webhook_records", force: :cascade do |t|
    t.jsonb "params"
    t.string "source"
    t.datetime "processed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "notes"
    t.index ["source", "processed_at"], name: "index_webhook_records_on_source_and_processed_at"
  end

  create_table "zeta_tags", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_zeta_tags_on_lower_name", unique: true
    t.index ["deleted_at"], name: "index_zeta_tags_on_deleted_at"
    t.index ["user_id"], name: "index_zeta_tags_on_user_id", unique: true, where: "(deleted_at IS NULL)"
  end

  add_foreign_key "account_teams", "accounts"
  add_foreign_key "account_teams", "teams"
  add_foreign_key "automation_instances", "automation_rules"
  add_foreign_key "automation_instances", "automations"
  add_foreign_key "automation_rules", "automations"
  add_foreign_key "automations", "accounts"
  add_foreign_key "automations", "users", column: "creator_id"
  add_foreign_key "automations", "users", column: "owner_id"
  add_foreign_key "feature_accesses", "features"
  add_foreign_key "payment_digests", "users"
  add_foreign_key "tax_filings", "users"
  add_foreign_key "team_memberships", "teams"
  add_foreign_key "team_memberships", "users"
  add_foreign_key "teams", "users", column: "creator_id"

  create_view "onboarding_to_funding_reports", sql_definition: <<-SQL
      SELECT (timezone('America/New_York'::text, timezone('UTC'::text, u.created_at)))::timestamp(6) without time zone AS created_at,
      u.id AS user_id,
      (count(app.id) > 0) AS account_app_exists,
      (count(app.id) FILTER (WHERE ((app.status)::text = 'approved'::text)) > 0) AS app_approved,
      count(a.id) FILTER (WHERE (a.closed_at IS NOT NULL)) AS account_closed_count,
      (count(a.id) FILTER (WHERE (a.initially_funded_at IS NOT NULL)) > 0) AS account_funded,
      min(a.first_transfer_scheduled_at) AS first_transfer_scheduled_at,
      sum(a.last_available_balance) AS account_balances,
      (user_ap.invited_partner_at IS NOT NULL) AS invite_sent,
      (count(partner_ap.id) FILTER (WHERE (partner_ap.claimed_invitation_at IS NOT NULL)) > 0) AS invite_claimed,
      user_ap.signup_modality,
      array_to_string(array_agg(partner_ap.signup_flow), ', '::text) AS partner_signup_flow,
      user_ap.signup_flow
     FROM (((((((users u
       LEFT JOIN team_memberships tm ON ((tm.user_id = u.id)))
       LEFT JOIN teams t ON ((tm.team_id = t.id)))
       LEFT JOIN relationships r ON ((r.user_ids @> ARRAY[(u.id)::text])))
       LEFT JOIN account_applications app ON ((app.deprecated_user_ids @> ARRAY[(u.id)::text])))
       LEFT JOIN accounts a ON ((a.id = app.account_id)))
       LEFT JOIN analytics_profiles user_ap ON ((u.id = user_ap.user_id)))
       LEFT JOIN analytics_profiles partner_ap ON (((r.user_ids @> ARRAY[(partner_ap.user_id)::text]) AND (partner_ap.user_id <> u.id))))
    WHERE (((u.user_type)::text = 'primary'::text) AND (app.archived_at IS NULL))
    GROUP BY u.id, user_ap.id;
  SQL
  create_view "daily_application_metrics", sql_definition: <<-SQL
      WITH raw_numbers AS (
           SELECT (u_data.created_at)::date AS "Application Started",
              count(u_data.user_id) AS "App Starts",
              count(u_data.user_id) FILTER (WHERE (u_data.account_app_exists IS TRUE)) AS "App Submits",
              count(u_data.user_id) FILTER (WHERE (u_data.app_approved IS TRUE)) AS "Account opens",
              sum(u_data.account_closed_count) AS "Accounts closed",
              count(u_data.user_id) FILTER (WHERE ((u_data.first_transfer_scheduled_at IS NOT NULL) OR u_data.account_funded)) AS "Initiated Funding",
              count(u_data.user_id) FILTER (WHERE ((u_data.first_transfer_scheduled_at - u_data.created_at) < 'P2D'::interval)) AS "24 hour Initiated Funding",
              count(u_data.user_id) FILTER (WHERE (u_data.account_funded IS TRUE)) AS "Funded",
              count(u_data.user_id) FILTER (WHERE (u_data.invite_sent IS TRUE)) AS "Sent Invite",
              count(u_data.user_id) FILTER (WHERE (u_data.invite_claimed IS TRUE)) AS "Claimed Invite",
              count(u_data.user_id) FILTER (WHERE ((u_data.signup_modality)::text = 'web'::text)) AS "Web Signups",
              count(u_data.user_id) FILTER (WHERE ((u_data.signup_modality)::text = 'android'::text)) AS "Android Signups",
              count(u_data.user_id) FILTER (WHERE ((u_data.signup_modality)::text = 'ios'::text)) AS "iOS Signups",
              count(u_data.user_id) FILTER (WHERE ((u_data.signup_modality)::text <> ALL (ARRAY[('web'::character varying)::text, ('android'::character varying)::text, ('ios'::character varying)::text]))) AS "Other Signups",
              count(u_data.user_id) FILTER (WHERE (u_data.partner_signup_flow = 'pass-the-phone'::text)) AS "Pass the Phone Flow",
              count(u_data.user_id) FILTER (WHERE (u_data.partner_signup_flow = 'invite'::text)) AS "Invite Flow",
              count(u_data.user_id) FILTER (WHERE (u_data.partner_signup_flow <> ALL (ARRAY['pass-the-phone'::text, 'invite'::text]))) AS "Other Flow"
             FROM onboarding_to_funding_reports u_data
            GROUP BY ((u_data.created_at)::date)
          )
   SELECT raw_numbers."Application Started",
      raw_numbers."App Starts",
      raw_numbers."App Submits",
      raw_numbers."Account opens",
      raw_numbers."Accounts closed",
      raw_numbers."Initiated Funding",
      raw_numbers."24 hour Initiated Funding",
      raw_numbers."Funded",
      raw_numbers."Sent Invite",
      raw_numbers."Claimed Invite",
      raw_numbers."Web Signups",
      raw_numbers."Android Signups",
      raw_numbers."iOS Signups",
      raw_numbers."Other Signups",
      raw_numbers."Pass the Phone Flow",
      raw_numbers."Invite Flow",
      raw_numbers."Other Flow",
      ((raw_numbers."App Submits")::double precision / (raw_numbers."App Starts")::double precision) AS "Registration %",
          CASE
              WHEN (raw_numbers."App Submits" = 0) THEN (0)::double precision
              ELSE ((raw_numbers."Account opens")::double precision / (raw_numbers."App Submits")::double precision)
          END AS "Approval %",
          CASE
              WHEN (raw_numbers."Account opens" = 0) THEN (0)::double precision
              ELSE ((raw_numbers."Funded")::double precision / (raw_numbers."Account opens")::double precision)
          END AS "Funded %",
          CASE
              WHEN (raw_numbers."Account opens" = 0) THEN (0)::double precision
              ELSE ((raw_numbers."Initiated Funding")::double precision / (raw_numbers."Account opens")::double precision)
          END AS "Initiated Fund %",
          CASE
              WHEN (raw_numbers."Account opens" = 0) THEN (0)::double precision
              ELSE ((raw_numbers."24 hour Initiated Funding")::double precision / (raw_numbers."Account opens")::double precision)
          END AS "24 Hours Initiated Fund %",
      ((raw_numbers."Account opens")::double precision / (raw_numbers."App Starts")::double precision) AS "Start to approved conversion %",
      ((raw_numbers."Sent Invite")::double precision / (raw_numbers."App Starts")::double precision) AS "Sent Invite %",
      ((raw_numbers."Claimed Invite")::double precision / (raw_numbers."App Starts")::double precision) AS "Claimed Invite %"
     FROM raw_numbers
    ORDER BY raw_numbers."Application Started" DESC;
  SQL
  create_view "hourly_application_metrics", sql_definition: <<-SQL
      WITH raw_numbers AS (
           SELECT date_trunc('hour'::text, u_data.created_at) AS "Application Started",
              count(u_data.user_id) AS "App Starts",
              count(u_data.user_id) FILTER (WHERE (u_data.account_app_exists IS TRUE)) AS "App Submits",
              count(u_data.user_id) FILTER (WHERE (u_data.app_approved IS TRUE)) AS "Account opens",
              sum(u_data.account_closed_count) AS "Accounts closed",
              count(u_data.user_id) FILTER (WHERE ((u_data.first_transfer_scheduled_at IS NOT NULL) OR u_data.account_funded)) AS "Initiated Funding",
              count(u_data.user_id) FILTER (WHERE ((u_data.first_transfer_scheduled_at - u_data.created_at) < 'P2D'::interval)) AS "24 hour Initiated Funding",
              count(u_data.user_id) FILTER (WHERE (u_data.account_funded IS TRUE)) AS "Funded",
              count(u_data.user_id) FILTER (WHERE (u_data.invite_sent IS TRUE)) AS "Sent Invite",
              count(u_data.user_id) FILTER (WHERE (u_data.invite_claimed IS TRUE)) AS "Claimed Invite",
              count(u_data.user_id) FILTER (WHERE ((u_data.signup_modality)::text = 'web'::text)) AS "Web Signups",
              count(u_data.user_id) FILTER (WHERE ((u_data.signup_modality)::text = 'android'::text)) AS "Android Signups",
              count(u_data.user_id) FILTER (WHERE ((u_data.signup_modality)::text = 'ios'::text)) AS "iOS Signups",
              count(u_data.user_id) FILTER (WHERE ((u_data.signup_modality)::text <> ALL (ARRAY[('web'::character varying)::text, ('android'::character varying)::text, ('ios'::character varying)::text]))) AS "Other Signups",
              count(u_data.user_id) FILTER (WHERE (u_data.partner_signup_flow = 'pass-the-phone'::text)) AS "Pass the Phone Flow",
              count(u_data.user_id) FILTER (WHERE (u_data.partner_signup_flow = 'invite'::text)) AS "Invite Flow",
              count(u_data.user_id) FILTER (WHERE (u_data.partner_signup_flow <> ALL (ARRAY['pass-the-phone'::text, 'invite'::text]))) AS "Other Flow"
             FROM onboarding_to_funding_reports u_data
            GROUP BY (date_trunc('hour'::text, u_data.created_at))
          )
   SELECT raw_numbers."Application Started",
      raw_numbers."App Starts",
      raw_numbers."App Submits",
      raw_numbers."Account opens",
      raw_numbers."Accounts closed",
      raw_numbers."Initiated Funding",
      raw_numbers."24 hour Initiated Funding",
      raw_numbers."Funded",
      raw_numbers."Sent Invite",
      raw_numbers."Claimed Invite",
      raw_numbers."Web Signups",
      raw_numbers."Android Signups",
      raw_numbers."iOS Signups",
      raw_numbers."Other Signups",
      raw_numbers."Pass the Phone Flow",
      raw_numbers."Invite Flow",
      raw_numbers."Other Flow",
      ((raw_numbers."App Submits")::double precision / (raw_numbers."App Starts")::double precision) AS "Registration %",
          CASE
              WHEN (raw_numbers."App Submits" = 0) THEN (0)::double precision
              ELSE ((raw_numbers."Account opens")::double precision / (raw_numbers."App Submits")::double precision)
          END AS "Approval %",
          CASE
              WHEN (raw_numbers."Account opens" = 0) THEN (0)::double precision
              ELSE ((raw_numbers."Funded")::double precision / (raw_numbers."Account opens")::double precision)
          END AS "Funded %",
          CASE
              WHEN (raw_numbers."Account opens" = 0) THEN (0)::double precision
              ELSE ((raw_numbers."Initiated Funding")::double precision / (raw_numbers."Account opens")::double precision)
          END AS "Initiated Fund %",
          CASE
              WHEN (raw_numbers."Account opens" = 0) THEN (0)::double precision
              ELSE ((raw_numbers."24 hour Initiated Funding")::double precision / (raw_numbers."Account opens")::double precision)
          END AS "24 Hours Initiated Fund %",
      ((raw_numbers."Account opens")::double precision / (raw_numbers."App Starts")::double precision) AS "Start to approved conversion %",
      ((raw_numbers."Sent Invite")::double precision / (raw_numbers."App Starts")::double precision) AS "Sent Invite %",
      ((raw_numbers."Claimed Invite")::double precision / (raw_numbers."App Starts")::double precision) AS "Claimed Invite %"
     FROM raw_numbers
    ORDER BY raw_numbers."Application Started" DESC;
  SQL
  create_view "bill_history_items", sql_definition: <<-SQL
      SELECT b.id AS bill_id,
      tx.bill_payment_id,
      tx.id AS tran_id,
      tx.id,
      'transaction'::text AS item_type,
      tx.name,
      tx.occurred_at AS date,
          CASE
              WHEN (tx.pending IS TRUE) THEN 'pending'::text
              ELSE 'posted'::text
          END AS status,
      tx.amount_in_cents,
      tx.category_id,
      tx.owner_id,
      tx.subaccount_id
     FROM ((bills b
       JOIN bill_payments tx_bp ON ((tx_bp.bill_id = b.id)))
       JOIN trans tx ON ((tx.bill_payment_id = tx_bp.id)))
    WHERE (tx.archived_at IS NULL)
  UNION
   SELECT b.id AS bill_id,
      tx.bill_payment_id,
      tx.id AS tran_id,
      tx.id,
      'transaction'::text AS item_type,
      tx.name,
      tx.occurred_at AS date,
          CASE
              WHEN (tx.pending IS TRUE) THEN 'pending'::text
              ELSE 'posted'::text
          END AS status,
      tx.amount_in_cents,
      tx.category_id,
      tx.owner_id,
      tx.subaccount_id
     FROM ((bills b
       JOIN subaccounts s ON (((s.bill_id = b.id) AND ((s.type)::text = 'BillReserve'::text))))
       JOIN trans tx ON ((tx.subaccount_id = s.id)))
    WHERE (tx.archived_at IS NULL)
  UNION
   SELECT b.id AS bill_id,
      bp.id AS bill_payment_id,
      NULL::bigint AS tran_id,
      bp.id,
      'bill_payment'::text AS item_type,
      b.name,
      bp.due_date AS date,
      bp.status,
      bp.amount_in_cents,
      NULL::integer AS category_id,
      bp.skipped_by_id AS owner_id,
      NULL::integer AS subaccount_id
     FROM (bills b
       JOIN bill_payments bp ON (((bp.bill_id = b.id) AND ((bp.status)::text = 'skipped'::text))))
    ORDER BY 7 DESC;
  SQL
end
