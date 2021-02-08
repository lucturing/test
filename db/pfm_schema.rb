# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `rails
# db:schema:load`. When creating a new database, `rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema.define(version: 2020_11_06_185231) do
  # These are extensions that must be enabled in order to support this database
  enable_extension 'hstore'
  enable_extension 'pg_stat_statements'
  enable_extension 'plpgsql'
  enable_extension 'uuid-ossp'

  create_table 'account_balance_snapshots', force: :cascade do |t|
    t.datetime 'date'
    t.integer 'account_id'
    t.bigint 'amount_in_cents'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[account_id],
            name: 'index_account_balance_snapshots_on_account_id'
    t.index %w[date account_id],
            name: 'index_account_balance_snapshots_on_date_and_account_id',
            unique: true
  end

  create_table 'account_payment_tokens', force: :cascade do |t|
    t.integer 'account_id', null: false
    t.string 'token', null: false
    t.datetime 'deactivated_on'
    t.string 'processor', default: 'stripe', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'processor_token'
    t.index %w[account_id deactivated_on],
            name:
              'index_account_payment_tokens_on_account_id_and_deactivated_on'
    t.index %w[processor], name: 'index_account_payment_tokens_on_processor'
    t.index %w[processor_token],
            name: 'index_account_payment_tokens_on_processor_token',
            unique: true
    t.index %w[token], name: 'index_account_payment_tokens_on_token'
  end

  create_table 'accounts', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.integer 'institution_id'
    t.string 'nickname'
    t.string 'plaid_name'
    t.string 'public_token'
    t.string 'access_token'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'visibility', default: 'private'
    t.string 'ownership', default: 'personal'
    t.bigint 'available_balance'
    t.bigint 'current_balance'
    t.bigint 'account_limit'
    t.string 'mask'
    t.string 'plaid_official_name'
    t.string 'plaid_sub_type'
    t.string 'plaid_primary_type'
    t.datetime 'balance_updated_at'
    t.datetime 'transactions_updated_at'
    t.string 'category', default: 'processing'
    t.boolean 'linked', default: false, null: false
    t.string 'plaid_webhook_id'
    t.datetime 'first_processing_completed_at'
    t.datetime 'historical_processing_completed_at'
    t.datetime 'unlinked_at'
    t.boolean 'system', default: false, null: false
    t.boolean 'shadow', default: false
    t.boolean 'do_not_sync', default: false
    t.boolean 'credit_api_enabled', default: false
    t.boolean 'partner_balance_viewable', default: false, null: false
    t.boolean 'partner_transaction_viewable', default: false, null: false
    t.datetime 'no_transactions_before'
    t.text 'plaid_available_products', default: [], array: true
    t.datetime 'offlined_at'
    t.datetime 'closed_at'
    t.string 'access_token_at_close'
    t.boolean 'offline', default: false
    t.integer 'promoted_to_account_id'
    t.index %w[access_token_at_close],
            name: 'index_accounts_on_access_token_at_close'
    t.index %w[category], name: 'index_accounts_on_category'
    t.index %w[closed_at], name: 'index_accounts_on_closed_at'
    t.index %w[credit_api_enabled], name: 'index_accounts_on_credit_api_enabled'
    t.index %w[do_not_sync], name: 'index_accounts_on_do_not_sync'
    t.index %w[first_processing_completed_at],
            name: 'index_accounts_on_first_processing_completed_at'
    t.index %w[historical_processing_completed_at],
            name: 'index_accounts_on_historical_processing_completed_at'
    t.index %w[institution_id], name: 'index_accounts_on_institution_id'
    t.index %w[nickname], name: 'index_accounts_on_nickname'
    t.index %w[offline], name: 'index_accounts_on_offline'
    t.index %w[offlined_at], name: 'index_accounts_on_offlined_at'
    t.index %w[ownership], name: 'index_accounts_on_ownership'
    t.index %w[plaid_available_products],
            name: 'index_accounts_on_plaid_available_products'
    t.index %w[plaid_name], name: 'index_accounts_on_plaid_name'
    t.index %w[plaid_webhook_id], name: 'index_accounts_on_plaid_webhook_id'
    t.index %w[shadow], name: 'index_accounts_on_shadow'
    t.index %w[system], name: 'index_accounts_on_system'
    t.index %w[unlinked_at], name: 'index_accounts_on_unlinked_at'
    t.index %w[user_id], name: 'index_accounts_on_user_id'
    t.index %w[visibility], name: 'index_accounts_on_visibility'
  end

  create_table 'affiliate_invoices', force: :cascade do |t|
    t.integer 'affiliate_id', null: false
    t.datetime 'billing_start', null: false
    t.datetime 'billing_end', null: false
    t.datetime 'published_at'
    t.datetime 'paid_at'
    t.integer 'payer_id'
    t.string 'payment_method'
    t.integer 'publisher_id'
    t.integer 'total_clicks', default: 0
    t.integer 'billable_units', default: 0
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'billable_units_edited_by_id'
    t.index %w[affiliate_id billing_end],
            name: 'index_affiliate_invoices_on_affiliate_id_and_billing_end',
            unique: true
    t.index %w[affiliate_id billing_start],
            name: 'index_affiliate_invoices_on_affiliate_id_and_billing_start',
            unique: true
    t.index %w[billing_end], name: 'index_affiliate_invoices_on_billing_end'
    t.index %w[billing_start], name: 'index_affiliate_invoices_on_billing_start'
    t.index %w[paid_at], name: 'index_affiliate_invoices_on_paid_at'
    t.index %w[published_at], name: 'index_affiliate_invoices_on_published_at'
  end

  create_table 'affiliate_logs', force: :cascade do |t|
    t.integer 'affiliate_id'
    t.integer 'user_id'
    t.string 'token'
    t.string 'status'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'affiliate_invoice_id'
    t.datetime 'converted_at'
    t.string 'external_uid'
    t.index %w[affiliate_id], name: 'index_affiliate_logs_on_affiliate_id'
    t.index %w[affiliate_invoice_id],
            name: 'index_affiliate_logs_on_affiliate_invoice_id'
    t.index %w[converted_at], name: 'index_affiliate_logs_on_converted_at'
    t.index %w[status], name: 'index_affiliate_logs_on_status'
    t.index %w[token], name: 'index_affiliate_logs_on_token'
    t.index %w[user_id], name: 'index_affiliate_logs_on_user_id'
  end

  create_table 'affiliate_postback_logs', force: :cascade do |t|
    t.integer 'affiliate_id', null: false
    t.integer 'affiliate_log_id', null: false
    t.string 'status', default: 'pending', null: false
    t.string 'url', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.text 'response'
    t.index %w[affiliate_id],
            name: 'index_affiliate_postback_logs_on_affiliate_id'
    t.index %w[affiliate_log_id],
            name: 'index_affiliate_postback_logs_on_affiliate_log_id'
  end

  create_table 'affiliates', force: :cascade do |t|
    t.string 'name'
    t.string 'contact_email'
    t.string 'status'
    t.string 'website'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'user_id'
    t.string 'phone_number'
    t.string 'instagram'
    t.string 'twitter'
    t.string 'facebook'
    t.string 'paypal_email'
    t.string 'street_address'
    t.string 'city'
    t.string 'state'
    t.string 'postal_code'
    t.string 'country'
    t.string 'postback_url'
    t.index %w[status], name: 'index_affiliates_on_status'
    t.index %w[user_id], name: 'index_affiliates_on_user_id'
  end

  create_table 'amount_predictions', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'scope', null: false
    t.string 'category', null: false
    t.integer 'amount_in_cents', default: 0, null: false
    t.integer 'certainty', default: 0, null: false
    t.datetime 'prediction_date', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[category], name: 'index_amount_predictions_on_category'
    t.index %w[prediction_date],
            name: 'index_amount_predictions_on_prediction_date'
    t.index %w[scope], name: 'index_amount_predictions_on_scope'
    t.index %w[user_id scope prediction_date category],
            name: 'prediction_uniqueness', unique: true
  end

  create_table 'analytics_events', force: :cascade do |t|
    t.string 'name', null: false
    t.jsonb 'data', default: {}
    t.datetime 'processed_at'
    t.string 'source'
    t.string 'target', default: 'system', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.boolean 'do_not_syndicate', default: false
    t.integer 'reportable_identity_id', null: false
    t.string 'ip_address'
    t.index %w[name], name: 'index_analytics_events_on_name'
    t.index %w[reportable_identity_id],
            name: 'index_analytics_events_on_reportable_identity_id'
    t.index %w[source], name: 'index_analytics_events_on_source'
  end

  create_table 'app_metrics', force: :cascade do |t|
    t.hstore 'metrics', default: {}, null: false
    t.datetime 'event_date'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[event_date], name: 'index_app_metrics_on_event_date'
  end

  create_table 'balance_adjustments', force: :cascade do |t|
    t.integer 'account_id', null: false
    t.integer 'transaction_id', null: false
    t.integer 'adjuster_id', null: false
    t.string 'modifier', default: 'debit', null: false
    t.integer 'amount_in_cents', null: false
    t.integer 'starting_balance_in_cents', null: false
    t.integer 'ending_balance_in_cents', null: false
    t.string 'status', default: 'pending', null: false
    t.datetime 'posted_at'
    t.datetime 'reverted_at'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[account_id], name: 'index_balance_adjustments_on_account_id'
    t.index %w[status], name: 'index_balance_adjustments_on_status'
    t.index %w[transaction_id],
            name: 'index_balance_adjustments_on_transaction_id'
  end

  create_table 'bill_payment_suggestions', force: :cascade do |t|
    t.integer 'bill_id', null: false
    t.integer 'transaction_id', null: false
    t.string 'status', default: 'suggested'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'expected_amount_in_cents'
    t.index %w[bill_id], name: 'index_bill_payment_suggestions_on_bill_id'
    t.index %w[transaction_id],
            name: 'index_bill_payment_suggestions_on_transaction_id',
            unique: true
  end

  create_table 'bill_payments', force: :cascade do |t|
    t.integer 'bill_id', null: false
    t.integer 'amount_in_cents', null: false
    t.string 'recurring_type', null: false
    t.datetime 'date', null: false
    t.string 'status', default: 'unpaid', null: false
    t.text 'status_changes', default: [], array: true
    t.integer 'transaction_id'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.datetime 'marked_on'
    t.datetime 'schedule_date'
    t.datetime 'user_changed_amount_on'
    t.datetime 'system_changed_amount_on'
    t.integer 'bill_payment_suggestion_id'
    t.datetime 'user_notified_at'
    t.index %w[bill_id date],
            name: 'index_bill_payments_on_bill_id_and_date', unique: true
    t.index %w[bill_id status date],
            name: 'index_bill_payments_on_bill_id_and_status_and_date'
    t.index %w[transaction_id],
            name: 'index_bill_payments_on_transaction_id', unique: true
  end

  create_table 'bills', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'ownership', default: 'personal'
    t.string 'nickname'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.hstore 'historical_amounts', default: {}, null: false
    t.datetime 'deleted_on'
    t.string 'category'
    t.integer 'originating_transaction_id'
    t.string 'recurring_type', default: 'monthly'
    t.datetime 'initial_due_date'
    t.datetime 'active_on'
    t.integer 'reminder_user_ids', default: [], array: true
    t.jsonb 'payments', default: {}, null: false
    t.text 'feedback'
    t.text 'reminder_types', default: [], array: true
    t.string 'emoji', default: 'Misc'
    t.boolean 'budget_included', default: false, null: false
    t.integer 'amount_in_cents', default: 0, null: false
    t.datetime 'stopped_at'
    t.datetime 'initial_due_date_two'
    t.date 'last_pmt_date'
    t.index %w[active_on], name: 'index_bills_on_active_on'
    t.index %w[budget_included], name: 'index_bills_on_budget_included'
    t.index %w[category], name: 'index_bills_on_category'
    t.index %w[deleted_on], name: 'index_bills_on_deleted_on'
    t.index %w[id], name: 'index_bills_on_id'
    t.index %w[initial_due_date], name: 'index_bills_on_initial_due_date'
    t.index %w[originating_transaction_id],
            name: 'index_bills_on_originating_transaction_id', unique: true
    t.index %w[ownership], name: 'index_bills_on_ownership'
    t.index %w[reminder_types], name: 'index_bills_on_reminder_types'
    t.index %w[user_id], name: 'index_bills_on_user_id'
  end

  create_table 'budget_records', force: :cascade do |t|
    t.datetime 'start_date', null: false
    t.datetime 'end_date', null: false
    t.string 'scope', default: 'personal', null: false
    t.text 'user_ids', default: [], array: true
    t.jsonb 'savings', default: {}, null: false
    t.jsonb 'income', default: {}, null: false
    t.jsonb 'spend', default: {}, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'last_editor_id'
    t.index %w[end_date], name: 'index_budget_records_on_end_date'
    t.index %w[scope], name: 'index_budget_records_on_scope'
    t.index %w[start_date], name: 'index_budget_records_on_start_date'
    t.index %w[user_ids start_date scope],
            name: 'budget_record_users_start_scope', unique: true
    t.index %w[user_ids], name: 'index_budget_records_on_user_ids', using: :gin
  end

  create_table 'cash_flow_settings', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.boolean 'personal_enabled', default: true, null: false
    t.boolean 'shared_enabled', default: true, null: false
    t.string 'shared_scope', default: 'portion', null: false
    t.boolean 'partner_enabled', default: false, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.text 'ignored_personal_categories', default: [], array: true
    t.text 'ignored_shared_categories', default: [], array: true
    t.index %w[user_id], name: 'index_cash_flow_settings_on_user_id'
  end

  create_table 'categories', force: :cascade do |t|
    t.string 'name', null: false
    t.integer 'source_category_id'
    t.integer 'creator_id'
    t.string 'budget_target', default: 'spend'
    t.integer 'category_set_id', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'hashtag'
    t.string 'maps_to'
    t.index %w[budget_target], name: 'index_categories_on_budget_target'
    t.index %w[category_set_id], name: 'index_categories_on_category_set_id'
    t.index %w[maps_to], name: 'index_categories_on_maps_to'
    t.index %w[name], name: 'index_categories_on_name'
  end

  create_table 'category_budgets', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'scope', default: 'personal', null: false
    t.string 'root_category_name', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'three_month_mean'
    t.boolean 'display_in_overview', default: true
    t.boolean 'include_in_budget', default: true
    t.string 'grouping', default: 'spend'
  end

  create_table 'category_mappings', force: :cascade do |t|
    t.string 'source_name', null: false
    t.string 'name', null: false
    t.string 'scope', default: 'transaction', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[name], name: 'index_category_mappings_on_name'
    t.index %w[source_name],
            name: 'index_category_mappings_on_source_name', unique: true
  end

  create_table 'category_sets', force: :cascade do |t|
    t.text 'user_ids', default: [], array: true
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[user_ids], name: 'index_category_sets_on_user_ids', using: :gin
  end

  create_table 'concierge_profiles', force: :cascade do |t|
    t.integer 'user_id'
    t.string 'stripe_customer_id'
    t.string 'stripe_payment_id'
    t.string 'email', null: false
    t.string 'postal_code'
    t.string 'address_one'
    t.string 'address_two'
    t.string 'city'
    t.string 'state'
    t.boolean 'chat_preferred', default: false
    t.boolean 'text_preferred', default: false
    t.boolean 'email_preferred', default: false
    t.string 'phone_number'
    t.text 'need_help_with'
    t.string 'who'
    t.text 'expectation'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'plan_name'
    t.index %w[email], name: 'index_concierge_profiles_on_email', unique: true
    t.index %w[stripe_customer_id],
            name: 'index_concierge_profiles_on_stripe_customer_id', unique: true
    t.index %w[user_id],
            name: 'index_concierge_profiles_on_user_id', unique: true
  end

  create_table 'content_items', force: :cascade do |t|
    t.string 'content_type', null: false
    t.text 'content', null: false
    t.string 'slug', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[slug], name: 'index_content_items_on_slug', unique: true
  end

  create_table 'custom_insights', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'scope', null: false
    t.string 'query', null: false
    t.datetime 'start_date', null: false
    t.datetime 'end_date', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[user_id scope query],
            name: 'index_custom_insights_on_user_id_and_scope_and_query',
            unique: true
    t.index %w[user_id scope],
            name: 'index_custom_insights_on_user_id_and_scope'
    t.index %w[user_id], name: 'index_custom_insights_on_user_id'
  end

  create_table 'data_anomalies', force: :cascade do |t|
    t.string 'category', null: false
    t.integer 'anomalous_object_id', null: false
    t.string 'anomalous_object_type', null: false
    t.text 'message', null: false
    t.boolean 'dismissed', default: false, null: false
    t.jsonb 'context'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.boolean 'unresolvable', default: false, null: false
    t.index %w[category], name: 'index_data_anomalies_on_category'
    t.index %w[dismissed], name: 'index_data_anomalies_on_dismissed'
    t.index %w[id], name: 'index_data_anomalies_on_id'
  end

  create_table 'device_tokens', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'token', null: false
    t.boolean 'active', default: true, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[active], name: 'index_device_tokens_on_active'
    t.index %w[token], name: 'index_device_tokens_on_token'
    t.index %w[user_id], name: 'index_device_tokens_on_user_id'
  end

  create_table 'digest_settings', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.boolean 'income', default: true, null: false
    t.boolean 'spending', default: true, null: false
    t.boolean 'budgets', default: true, null: false
    t.boolean 'savings', default: true, null: false
    t.boolean 'bills', default: true, null: false
    t.boolean 'splits', default: true, null: false
    t.boolean 'mentions', default: true, null: false
    t.boolean 'tasks', default: true, null: false
    t.boolean 'networth', default: true
    t.index %w[user_id], name: 'index_digest_settings_on_user_id'
  end

  create_table 'email_deliveries', force: :cascade do |t|
    t.string 'slug'
    t.datetime 'event_date'
    t.text 'receiver_ids', default: [], array: true
    t.hstore 'meta', default: {}, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'scope', null: false
    t.index %w[event_date], name: 'index_email_deliveries_on_event_date'
    t.index %w[scope], name: 'index_email_deliveries_on_scope'
    t.index %w[slug], name: 'index_email_deliveries_on_slug'
  end

  create_table 'email_digest_anomalies', force: :cascade do |t|
    t.string 'email_type'
    t.integer 'user_id'
    t.datetime 'start_date'
    t.datetime 'end_date'
    t.datetime 'reviewed_on'
    t.jsonb 'details'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
  end

  create_table 'external_account_ids', force: :cascade do |t|
    t.integer 'account_id', null: false
    t.string 'token', null: false
    t.boolean 'active', default: true
    t.boolean 'current', default: true
    t.datetime 'active_started_at'
    t.datetime 'active_ended_at'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[account_id current active],
            name:
              'index_external_account_ids_on_account_id_and_current_and_active'
    t.index %w[account_id token],
            name: 'index_external_account_ids_on_account_id_and_token',
            unique: true
    t.index %w[active], name: 'index_external_account_ids_on_active'
    t.index %w[active_ended_at],
            name: 'index_external_account_ids_on_active_ended_at'
    t.index %w[active_started_at],
            name: 'index_external_account_ids_on_active_started_at'
    t.index %w[current], name: 'index_external_account_ids_on_current'
    t.index %w[token], name: 'index_external_account_ids_on_token'
  end

  create_table 'external_authentication_accounts', force: :cascade do |t|
    t.integer 'user_id'
    t.string 'type'
    t.boolean 'active', default: true
    t.hstore 'details', default: {}, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
  end

  create_table 'facts_facts', force: :cascade do |t|
    t.integer 'manager_id'
    t.jsonb 'result'
    t.boolean 'include'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
  end

  create_table 'facts_managers', force: :cascade do |t|
    t.string 'calc_type'
    t.integer 'job_count'
    t.integer 'completed_job_count'
    t.jsonb 'result'
    t.string 'status'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'initiator_type'
    t.integer 'initiator_id'
    t.index %w[initiator_type initiator_id],
            name: 'index_facts_managers_on_initiator_type_and_initiator_id'
  end

  create_table 'goals', force: :cascade do |t|
    t.string 'name', null: false
    t.text 'user_ids', default: [], null: false, array: true
    t.string 'ownership', default: 'personal', null: false
    t.string 'visibility', default: 'private', null: false
    t.bigint 'target_amount_in_cents', default: 0, null: false
    t.bigint 'primary_contribution_in_cents', default: 0, null: false
    t.bigint 'monthly_contribution_in_cents', default: 0, null: false
    t.datetime 'initial_target_date', null: false
    t.string 'goal_type', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.jsonb 'additional_data', default: {}, null: false
    t.string 'target_accounts'
    t.bigint 'secondary_contribution_in_cents'
    t.float 'monthly_contribution_shared_split'
    t.index %w[goal_type], name: 'index_goals_on_goal_type'
    t.index %w[ownership], name: 'index_goals_on_ownership'
    t.index %w[user_ids], name: 'index_goals_on_user_ids'
    t.index %w[visibility], name: 'index_goals_on_visibility'
  end

  create_table 'help_contacts', force: :cascade do |t|
    t.integer 'user_id'
    t.text 'question'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
  end

  create_table 'historical_trackings', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'scope', null: false
    t.string 'trackable_type', null: false
    t.integer 'trackable_id', null: false
    t.datetime 'date', null: false
    t.bigint 'amount_in_cents'
    t.jsonb 'meta', default: {}, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.datetime 'deleted_at'
  end

  create_table 'institutions', force: :cascade do |t|
    t.string 'name', null: false
    t.string 'plaid_id'
    t.text 'link_session_ids', default: [], array: true
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.text 'country_codes', default: [], array: true
    t.boolean 'has_mfa', default: false
    t.string 'mfa_code_type'
    t.text 'products', default: [], array: true
    t.text 'routing_numbers', default: [], array: true
    t.string 'primary_color'
    t.text 'logo_base64'
    t.text 'url'
    t.string 'item_login_status'
    t.datetime 'item_login_status_changed_at'
    t.string 'transaction_update_status'
    t.datetime 'transaction_update_status_changed_at'
    t.index %w[name], name: 'index_institutions_on_name'
    t.index %w[plaid_id], name: 'index_institutions_on_plaid_id'
  end

  create_table 'invitations', force: :cascade do |t|
    t.integer 'sender_id', null: false
    t.integer 'recipient_id', null: false
    t.string 'email'
    t.text 'body', null: false
    t.text 'subject', null: false
    t.text 'deliveries', default: [], array: true
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'verification_code'
    t.boolean 'claimed', default: false, null: false
    t.string 'onboarding_type', default: 'main', null: false
    t.boolean 'email_deliverable', default: true, null: false
    t.index %w[claimed], name: 'index_invitations_on_claimed'
  end

  create_table 'iou_adjustment_items', force: :cascade do |t|
    t.integer 'iou_payment_id', null: false
    t.integer 'iou_id', null: false
    t.integer 'amount_in_cents', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.datetime 'applied_at'
    t.index %w[iou_id], name: 'index_iou_adjustment_items_on_iou_id'
    t.index %w[iou_payment_id],
            name: 'index_iou_adjustment_items_on_iou_payment_id'
  end

  create_table 'iou_items', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.integer 'account_id', null: false
    t.integer 'amount_in_cents', null: false
    t.integer 'transaction_id', null: false
    t.boolean 'shared_account', default: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.datetime 'settled_at'
    t.index %w[account_id], name: 'index_iou_items_on_account_id'
    t.index %w[settled_at], name: 'index_iou_items_on_settled_at'
    t.index %w[shared_account], name: 'index_iou_items_on_shared_account'
    t.index %w[transaction_id], name: 'index_iou_items_on_transaction_id'
    t.index %w[user_id account_id],
            name: 'index_iou_items_on_user_id_and_account_id'
    t.index %w[user_id], name: 'index_iou_items_on_user_id'
  end

  create_table 'iou_payments', force: :cascade do |t|
    t.integer 'payer_id', null: false
    t.string 'payer_type', null: false
    t.integer 'paid_id', null: false
    t.string 'paid_type', null: false
    t.integer 'amount_in_cents', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.boolean 'internal', default: false, null: false
    t.index %w[internal], name: 'index_iou_payments_on_internal'
    t.index %w[paid_id paid_type],
            name: 'index_iou_payments_on_paid_id_and_paid_type'
    t.index %w[payer_id payer_type],
            name: 'index_iou_payments_on_payer_id_and_payer_type'
  end

  create_table 'ious', force: :cascade do |t|
    t.integer 'ower_id', null: false
    t.string 'ower_type', null: false
    t.integer 'owed_id', null: false
    t.string 'owed_type', null: false
    t.integer 'creator_id'
    t.integer 'transaction_id', null: false
    t.integer 'amount_in_cents', null: false
    t.integer 'amount_remaining_in_cents', null: false
    t.string 'status', default: 'unpaid', null: false
    t.datetime 'settled_at'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[owed_id owed_type], name: 'index_ious_on_owed_id_and_owed_type'
    t.index %w[ower_id ower_type], name: 'index_ious_on_ower_id_and_ower_type'
    t.index %w[status], name: 'index_ious_on_status'
    t.index %w[transaction_id], name: 'index_ious_on_transaction_id'
  end

  create_table 'kpi_records', force: :cascade do |t|
    t.string 'range_type'
    t.datetime 'range_start_date'
    t.integer 'registered_couples'
    t.integer 'activated_couples'
    t.integer 'engaged_couples'
    t.integer 'invited_couples'
    t.integer 'two_partner_couples'
    t.integer 'retained_couples'
    t.integer 'retained_couples_web'
    t.integer 'retained_couples_mobile'
    t.integer 'retained_couples_email'
    t.integer 'average_number_of_engaged_days'
    t.integer 'average_number_of_engaged_days_web'
    t.integer 'average_number_of_engaged_days_mobile'
    t.integer 'average_number_of_engaged_days_email'
    t.jsonb 'cohort_retention'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'paid_impressions', default: 0
    t.integer 'organic_impressions', default: 0
    t.integer 'fb_paid_impressions', default: 0
    t.integer 'not_fb_paid_impressions', default: 0
    t.integer 'paid_registrations', default: 0
    t.integer 'organic_registrations', default: 0
    t.integer 'fb_paid_registrations', default: 0
    t.integer 'not_fb_paid_registrations', default: 0
    t.integer 'paid_activations', default: 0
    t.integer 'organic_activations', default: 0
    t.integer 'fb_paid_activations', default: 0
    t.integer 'not_fb_paid_activations', default: 0
    t.integer 'referral_invites_sent', default: 0
    t.integer 'referral_invites_claimed', default: 0
    t.integer 'referral_invites_activated', default: 0
    t.integer 'referral_general_claimed', default: 0
    t.integer 'referral_general_activated', default: 0
    t.integer 'deleted_couples_count', default: 0
    t.index %w[range_type range_start_date],
            name: 'index_kpi_records_on_range_type_and_range_start_date'
  end

  create_table 'link_logs', force: :cascade do |t|
    t.integer 'user_id'
    t.jsonb 'data', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'source', default: 'web'
    t.index %w[created_at], name: 'index_link_logs_on_created_at'
    t.index %w[user_id], name: 'index_link_logs_on_user_id'
  end

  create_table 'link_webhooks', force: :cascade do |t|
    t.jsonb 'response', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
  end

  create_table 'local_transaction_rules', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.jsonb 'filters', null: false
    t.jsonb 'effects', null: false
    t.boolean 'active', default: true, null: false
    t.integer 'added_by'
    t.integer 'transaction_rule_template_id'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'ownership', default: 'personal', null: false
    t.index %w[ownership], name: 'index_local_transaction_rules_on_ownership'
    t.index %w[user_id active],
            name: 'index_local_transaction_rules_on_user_id_and_active'
  end

  create_table 'mail_subscribers', force: :cascade do |t|
    t.integer 'user_id'
    t.jsonb 'data'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'reportable_identity_id'
    t.string 'email'
    t.datetime 'unsubscribed_at'
    t.text 'lists', default: [], array: true
    t.string 'mailchimp_id'
    t.string 'mailchimp_status'
    t.jsonb 'merge_fields', default: {}, null: false
    t.jsonb 'stats', default: {}, null: false
    t.string 'email_client'
    t.index %w[email], name: 'index_mail_subscribers_on_email'
    t.index %w[lists], name: 'index_mail_subscribers_on_lists', using: :gin
    t.index %w[reportable_identity_id],
            name: 'index_mail_subscribers_on_reportable_identity_id'
    t.index %w[updated_at], name: 'index_mail_subscribers_on_updated_at'
    t.index %w[user_id], name: 'index_mail_subscribers_on_user_id'
  end

  create_table 'memos', force: :cascade do |t|
    t.string 'body'
    t.integer 'source_id'
    t.string 'source_type'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'user_id', null: false
    t.index %w[source_id source_type],
            name: 'index_memos_on_source_id_and_source_type'
    t.index %w[user_id], name: 'index_memos_on_user_id'
  end

  create_table 'mention_notifications', force: :cascade do |t|
    t.integer 'mentioned_id', null: false
    t.integer 'user_id', null: false
    t.boolean 'delivered', default: false, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'memo_id'
    t.index %w[delivered], name: 'index_mention_notifications_on_delivered'
    t.index %w[memo_id], name: 'index_mention_notifications_on_memo_id'
    t.index %w[mentioned_id],
            name: 'index_mention_notifications_on_mentioned_id'
  end

  create_table 'monthly_notes', force: :cascade do |t|
    t.string 'ownership', null: false
    t.text 'user_ids', default: [], null: false, array: true
    t.datetime 'event_date', null: false
    t.text 'memo', default: ''
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[event_date], name: 'index_monthly_notes_on_event_date'
    t.index %w[ownership], name: 'index_monthly_notes_on_ownership'
    t.index %w[user_ids], name: 'index_monthly_notes_on_user_ids'
  end

  create_table 'pending_archives', force: :cascade do |t|
    t.integer 'original_tx_id', null: false
    t.integer 'account_id', null: false
    t.datetime 'source_date', null: false
    t.datetime 'transaction_date', null: false
    t.string 'category', null: false
    t.string 'allocation', null: false
    t.integer 'amount_in_cents', null: false
    t.boolean 'ignore', default: false, null: false
    t.string 'plaid_name', null: false
    t.string 'extracted_name', null: false
    t.string 'plaid_id', null: false
    t.integer 'promoted_to_id'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[account_id source_date amount_in_cents],
            name: 'by_account_date_amount'
    t.index %w[original_tx_id], name: 'index_pending_archives_on_original_tx_id'
    t.index %w[plaid_id], name: 'index_pending_archives_on_plaid_id'
    t.index %w[promoted_to_id], name: 'index_pending_archives_on_promoted_to_id'
  end

  create_table 'plaid_fail_logs', force: :cascade do |t|
    t.integer 'source_id'
    t.string 'source_type'
    t.string 'request_id'
    t.jsonb 'data'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
  end

  create_table 'push_events', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'event', null: false
    t.string 'title', null: false
    t.string 'body'
    t.integer 'push_rollup_id', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.jsonb 'meta', default: {}
    t.index %w[event], name: 'index_push_events_on_event'
    t.index %w[meta], name: 'index_push_events_on_meta'
    t.index %w[push_rollup_id], name: 'index_push_events_on_push_rollup_id'
    t.index %w[user_id], name: 'index_push_events_on_user_id'
  end

  create_table 'push_notification_logs', force: :cascade do |t|
    t.jsonb 'payload', default: {}, null: false
    t.jsonb 'response', default: {}, null: false
    t.string 'token', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'push_rollup_id'
    t.jsonb 'receipt'
    t.index %w[push_rollup_id],
            name: 'index_push_notification_logs_on_push_rollup_id'
  end

  create_table 'push_rollups', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'event', null: false
    t.string 'delivered_title'
    t.string 'delivered_body'
    t.datetime 'enqueued_at'
    t.datetime 'delivered_at'
    t.string 'status', default: 'pending', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.jsonb 'delivered_meta'
    t.index %w[event], name: 'index_push_rollups_on_event'
    t.index %w[user_id], name: 'index_push_rollups_on_user_id'
  end

  create_table 'queue_gates', force: :cascade do |t|
    t.string 'jid'
    t.string 'job_class', null: false
    t.jsonb 'args', default: {}, null: false
    t.datetime 'wait_until'
    t.string 'status', default: 'new'
    t.datetime 'job_started_at'
    t.datetime 'job_completed_at'
    t.string 'enqueued_by'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'args_checksum'
    t.index %w[args_checksum], name: 'index_queue_gates_on_args_checksum'
  end

  create_table 'quiz_responses', force: :cascade do |t|
    t.string 'quiz_type', null: false
    t.jsonb 'params', null: false
    t.integer 'user_id'
    t.hstore 'meta', default: {}, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
  end

  create_table 'referral_invitations', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'recipient_email', null: false
    t.datetime 'last_delivered_at'
    t.string 'status', default: 'pending', null: false
    t.integer 'referral_link_id', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[referral_link_id],
            name: 'index_referral_invitations_on_referral_link_id', unique: true
    t.index %w[status], name: 'index_referral_invitations_on_status'
    t.index %w[user_id], name: 'index_referral_invitations_on_user_id'
  end

  create_table 'referral_links', force: :cascade do |t|
    t.string 'slug', null: false
    t.integer 'owner_id', null: false
    t.string 'owner_type', null: false
    t.string 'location', default: '/', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[owner_id owner_type],
            name: 'index_referral_links_on_owner_id_and_owner_type'
    t.index %w[slug], name: 'index_referral_links_on_slug'
  end

  create_table 'relationship_merger_jobs', force: :cascade do |t|
    t.integer 'invitation_id', null: false
    t.string 'status', default: 'pending', null: false
    t.integer 'initiated_by', null: false
    t.datetime 'ended_at'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[invitation_id],
            name: 'index_relationship_merger_jobs_on_invitation_id',
            unique: true
  end

  create_table 'relationships', force: :cascade do |t|
    t.text 'user_ids', default: [], array: true
    t.string 'relationship_type'
    t.boolean 'active', default: true
    t.integer 'creator_id', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'team_name'
    t.index %w[active], name: 'index_relationships_on_active'
    t.index %w[creator_id], name: 'index_relationships_on_creator_id'
    t.index %w[user_ids], name: 'index_relationships_on_user_ids', using: :gin
  end

  create_table 'reportable_events', force: :cascade do |t|
    t.integer 'reportable_identity_id', null: false
    t.string 'event', null: false
    t.datetime 'event_at', null: false
    t.jsonb 'meta', default: {}, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[event], name: 'index_reportable_events_on_event'
    t.index %w[event_at], name: 'index_reportable_events_on_event_at'
    t.index %w[meta], name: 'index_reportable_events_on_meta'
    t.index %w[reportable_identity_id event],
            name: 'index_reportable_events_on_reportable_identity_id_and_event'
  end

  create_table 'reportable_identities', force: :cascade do |t|
    t.integer 'source_id'
    t.string 'status'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'source_type', default: 'User', null: false
    t.string 'engagement_status'
    t.uuid 'global_id', default: -> { 'uuid_generate_v4()' }, null: false
    t.string 'phone_number'
    t.string 'mobile_type'
    t.datetime 'deleted_at'
    t.string 'deletion_reason'
    t.string 'ip_address'
    t.string 'connection'
    t.string 'language'
    t.string 'platform'
    t.integer 'screen_height'
    t.integer 'screen_width'
    t.integer 'screen_pixel_depth'
    t.integer 'relationship_id'
    t.string 'cohort_name'
    t.string 'merge_type'
    t.string 'deletion_grouping'
    t.index %w[engagement_status],
            name: 'index_reportable_identities_on_engagement_status'
    t.index %w[ip_address], name: 'index_reportable_identities_on_ip_address'
    t.index %w[mobile_type], name: 'index_reportable_identities_on_mobile_type'
    t.index %w[phone_number],
            name: 'index_reportable_identities_on_phone_number'
    t.index %w[source_id source_type],
            name: 'index_reportable_identities_on_source_id_and_source_type',
            unique: true
    t.index %w[source_type], name: 'index_reportable_identities_on_source_type'
    t.index %w[status], name: 'index_reportable_identities_on_status'
  end

  create_table 'reports', force: :cascade do |t|
    t.string 'report_name'
    t.string 'file_url'
    t.integer 'user_id'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.datetime 'start_date'
    t.datetime 'end_date'
  end

  create_table 'short_links', force: :cascade do |t|
    t.string 'slug', null: false
    t.text 'location', null: false
    t.text 'clicked_on', default: [], array: true
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'external_url'
    t.index %w[slug], name: 'index_short_links_on_slug', unique: true
  end

  create_table 'source_categories', force: :cascade do |t|
    t.string 'name', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'root'
    t.string 'budget_target', default: 'spend'
    t.index %w[budget_target], name: 'index_source_categories_on_budget_target'
    t.index %w[name], name: 'index_source_categories_on_name', unique: true
    t.index %w[root], name: 'index_source_categories_on_root'
  end

  create_table 'stripe_logs', force: :cascade do |t|
    t.integer 'user_id'
    t.string 'action'
    t.jsonb 'args'
    t.jsonb 'response'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
  end

  create_table 'subscription_payments', force: :cascade do |t|
    t.integer 'subscription_id', null: false
    t.datetime 'payment_date', null: false
    t.integer 'amount_in_cents', default: 0, null: false
    t.string 'status', default: 'pending', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[payment_date],
            name: 'index_subscription_payments_on_payment_date'
    t.index %w[subscription_id],
            name: 'index_subscription_payments_on_subscription_id'
  end

  create_table 'subscription_plans', force: :cascade do |t|
    t.string 'processor', default: 'stripe', null: false
    t.string 'token'
    t.integer 'amount_in_cents', default: 0, null: false
    t.datetime 'deactivated_on'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'name'
    t.index %w[deactivated_on],
            name: 'index_subscription_plans_on_deactivated_on'
    t.index %w[token], name: 'index_subscription_plans_on_token', unique: true
  end

  create_table 'subscriptions', force: :cascade do |t|
    t.integer 'subscription_plan_id', null: false
    t.integer 'user_id', null: false
    t.string 'payment_method_type'
    t.integer 'payment_method_id'
    t.datetime 'canceled_at'
    t.integer 'canceled_by_user_id'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'processor', default: 'stripe'
    t.string 'token'
    t.index %w[subscription_plan_id],
            name: 'index_subscriptions_on_subscription_plan_id'
    t.index %w[token], name: 'index_subscriptions_on_token'
    t.index %w[user_id], name: 'index_subscriptions_on_user_id'
  end

  create_table 'sync_events', force: :cascade do |t|
    t.string 'name'
    t.datetime 'completed_at'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[completed_at], name: 'index_sync_events_on_completed_at'
    t.index %w[name completed_at],
            name: 'index_sync_events_on_name_and_completed_at'
    t.index %w[name], name: 'index_sync_events_on_name'
  end

  create_table 'tasks', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'name', null: false
    t.string 'description'
    t.integer 'creator_id'
    t.datetime 'completed_at'
    t.integer 'completed_by_id'
    t.integer 'related_task_id'
    t.string 'event'
    t.string 'source_type'
    t.integer 'source_id'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.integer 'order'
    t.index %w[completed_at], name: 'index_tasks_on_completed_at'
    t.index %w[order], name: 'index_tasks_on_order'
    t.index %w[related_task_id], name: 'index_tasks_on_related_task_id'
    t.index %w[source_id], name: 'index_tasks_on_source_id'
    t.index %w[source_type], name: 'index_tasks_on_source_type'
    t.index %w[user_id], name: 'index_tasks_on_user_id'
  end

  create_table 'transaction_archives', force: :cascade do |t|
    t.integer 'original_transaction_id'
    t.integer 'account_id'
    t.string 'extracted_name'
    t.integer 'amount_in_cents'
    t.text 'categories', default: [], array: true
    t.string 'plaid_category_id'
    t.datetime 'transaction_date'
    t.hstore 'location'
    t.string 'plaid_name'
    t.hstore 'payment_meta'
    t.boolean 'pending'
    t.string 'plaid_transaction_id'
    t.string 'plaid_transaction_type'
    t.boolean 'ignore'
    t.boolean 'raise_for_review'
    t.string 'plaid_pending_transaction_id'
    t.string 'primary_category'
    t.boolean 'user_edited_primary_category'
    t.boolean 'post_processing_completed'
    t.integer 'inverse_transaction_id'
    t.integer 'reviewed_by_id'
    t.text 'local_transaction_rule_ids', default: [], array: true
    t.string 'allocation'
    t.integer 'vendor_matcher_id'
    t.integer 'vendor_id'
    t.datetime 'source_date'
    t.string 'category_set_by'
    t.integer 'category_mapping_id'
    t.datetime 'local_rules_applied_at'
    t.datetime 'processed_for_notifications_at'
    t.boolean 'parent'
    t.integer 'parent_id'
    t.integer 'external_account_id'
    t.text 'viewable_by', default: [], array: true
    t.text 'calculatable_by', default: [], array: true
    t.integer 'allocation_set_by'
    t.datetime 'post_processing_completed_at'
    t.integer 'ignore_set_by'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'derived_category'
    t.index %w[plaid_pending_transaction_id],
            name: 'index_transaction_archives_on_plaid_pending_transaction_id',
            unique: true
  end

  create_table 'transaction_change_details', force: :cascade do |t|
    t.integer 'transaction_id', null: false
    t.jsonb 'data', default: [], null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[transaction_id],
            name: 'index_transaction_change_details_on_transaction_id',
            unique: true
  end

  create_table 'transaction_change_logs', force: :cascade do |t|
    t.bigint 'transaction_id', null: false
    t.string 'field', null: false
    t.string 'field_data_type', null: false
    t.string 'previous_value'
    t.string 'new_value'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[created_at], name: 'index_transaction_change_logs_on_created_at'
    t.index %w[transaction_id],
            name: 'index_transaction_change_logs_on_transaction_id'
  end

  create_table 'transaction_rule_templates', force: :cascade do |t|
    t.string 'source_account_type', default: 'all'
    t.string 'source_field', null: false
    t.string 'source_matcher', null: false
    t.string 'affected_field', null: false
    t.string 'affected_value', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'matcher_type', default: 'regexp', null: false
    t.string 'name'
    t.boolean 'active', default: false, null: false
    t.string 'source_amount_type', default: 'all', null: false
    t.index %w[active], name: 'index_transaction_rule_templates_on_active'
    t.index %w[id], name: 'index_transaction_rule_templates_on_id'
    t.index %w[source_account_type],
            name: 'index_transaction_rule_templates_on_source_account_type'
    t.index %w[source_amount_type],
            name: 'index_transaction_rule_templates_on_source_amount_type'
  end

  create_table 'transaction_user_history_items', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.integer 'transaction_id', null: false
    t.string 'field', null: false
    t.string 'new_value', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[transaction_id],
            name: 'index_transaction_user_history_items_on_transaction_id'
    t.index %w[user_id], name: 'index_transaction_user_history_items_on_user_id'
  end

  create_table 'transaction_versions', force: :cascade do |t|
    t.string 'item_type', null: false
    t.integer 'item_id', null: false
    t.string 'event', null: false
    t.string 'whodunnit'
    t.text 'object'
    t.datetime 'created_at'
    t.index %w[item_type item_id],
            name: 'index_transaction_versions_on_item_type_and_item_id'
  end

  create_table 'transactions', force: :cascade do |t|
    t.integer 'account_id', null: false
    t.integer 'amount_in_cents', null: false
    t.text 'categories', default: [], array: true
    t.string 'plaid_category_id'
    t.datetime 'transaction_date', null: false
    t.hstore 'location', default: {}, null: false
    t.string 'plaid_name'
    t.hstore 'payment_meta', default: {}, null: false
    t.boolean 'pending', default: false
    t.string 'plaid_transaction_id'
    t.string 'plaid_transaction_type'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.boolean 'ignore', default: false
    t.boolean 'raise_for_review', default: false
    t.string 'plaid_pending_transaction_id'
    t.string 'primary_category'
    t.boolean 'user_edited_primary_category', default: false, null: false
    t.boolean 'post_processing_completed', default: false, null: false
    t.integer 'inverse_transaction_id'
    t.integer 'reviewed_by_id'
    t.string 'extracted_name'
    t.text 'local_transaction_rule_ids', default: [], array: true
    t.string 'allocation', default: 'unset', null: false
    t.integer 'vendor_matcher_id'
    t.integer 'vendor_id'
    t.datetime 'source_date', null: false
    t.string 'category_set_by'
    t.integer 'category_mapping_id'
    t.datetime 'post_processing_completed_at'
    t.datetime 'local_rules_applied_at'
    t.datetime 'processed_for_notifications_at'
    t.boolean 'parent', default: false
    t.integer 'parent_id'
    t.integer 'external_account_id'
    t.text 'viewable_by', default: [], null: false, array: true
    t.text 'calculatable_by', default: [], null: false, array: true
    t.integer 'allocation_set_by'
    t.integer 'ignore_set_by'
    t.string 'derived_category'
    t.string 'name', null: false
    t.integer 'name_edited_by_user_id'
    t.index %w[account_id vendor_id user_edited_primary_category],
            name: 'trans_field_rollup_3'
    t.index %w[allocation raise_for_review ignore], name: 'trans_field_rollup_2'
    t.index %w[calculatable_by],
            name: 'index_transactions_on_calculatable_by', using: :gin
    t.index %w[derived_category], name: 'index_transactions_on_derived_category'
    t.index %w[local_transaction_rule_ids],
            name: 'index_transactions_on_local_transaction_rule_ids',
            using: :gin
    t.index %w[name], name: 'index_transactions_on_name'
    t.index %w[name_edited_by_user_id],
            name: 'index_transactions_on_name_edited_by_user_id'
    t.index %w[parent_id], name: 'index_transactions_on_parent_id'
    t.index %w[plaid_transaction_id],
            name: 'index_transactions_on_plaid_transaction_id', unique: true
    t.index %w[post_processing_completed],
            name: 'index_transactions_on_post_processing_completed'
    t.index %w[primary_category], name: 'index_transactions_on_primary_category'
    t.index %w[transaction_date source_date],
            name: 'index_transactions_on_transaction_date_and_source_date'
    t.index %w[vendor_id], name: 'index_transactions_on_vendor_id'
    t.index %w[viewable_by],
            name: 'index_transactions_on_viewable_by', using: :gin
  end

  create_table 'tweet_logs', force: :cascade do |t|
    t.string 'message', null: false
    t.string 'handle', null: false
    t.datetime 'tweeted_at'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[handle], name: 'index_tweet_logs_on_handle'
    t.index %w[tweeted_at], name: 'index_tweet_logs_on_tweeted_at'
  end

  create_table 'user_alerts', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.string 'title', null: false
    t.string 'event', null: false
    t.integer 'source_id'
    t.string 'source_type'
    t.datetime 'dismissed_at'
    t.datetime 'actioned_at'
    t.datetime 'expires_at', null: false
    t.datetime 'expired_at'
    t.jsonb 'meta', default: {}, null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[actioned_at], name: 'index_user_alerts_on_actioned_at'
    t.index %w[dismissed_at], name: 'index_user_alerts_on_dismissed_at'
    t.index %w[expired_at], name: 'index_user_alerts_on_expired_at'
    t.index %w[expires_at], name: 'index_user_alerts_on_expires_at'
    t.index %w[source_id source_type],
            name: 'index_user_alerts_on_source_id_and_source_type'
    t.index %w[user_id], name: 'index_user_alerts_on_user_id'
  end

  create_table 'user_data_corrections', force: :cascade do |t|
    t.integer 'user_id', null: false
    t.integer 'originating_transaction_id', null: false
    t.string 'original_category', null: false
    t.string 'new_category', null: false
    t.integer 'vendor_matcher_id'
    t.integer 'vendor_id'
    t.integer 'local_transaction_rule_id'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[local_transaction_rule_id],
            name: 'index_user_data_corrections_on_local_transaction_rule_id'
    t.index %w[originating_transaction_id],
            name: 'index_user_data_corrections_on_originating_transaction_id'
    t.index %w[user_id], name: 'index_user_data_corrections_on_user_id'
    t.index %w[vendor_id], name: 'index_user_data_corrections_on_vendor_id'
    t.index %w[vendor_matcher_id],
            name: 'index_user_data_corrections_on_vendor_matcher_id'
  end

  create_table 'users', force: :cascade do |t|
    t.string 'email'
    t.hstore 'profile', default: {}, null: false
    t.text 'roles', default: [], array: true
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'encrypted_password', default: '', null: false
    t.string 'reset_password_token'
    t.datetime 'reset_password_sent_at'
    t.datetime 'remember_created_at'
    t.integer 'sign_in_count', default: 0, null: false
    t.datetime 'current_sign_in_at'
    t.datetime 'last_sign_in_at'
    t.inet 'current_sign_in_ip'
    t.inet 'last_sign_in_ip'
    t.datetime 'claimed_on'
    t.string 'claim_token'
    t.datetime 'locked_at'
    t.integer 'failed_attempts'
    t.string 'unlock_token'
    t.text 'enabled_features', default: [], array: true
    t.string 'cohort_name'
    t.boolean 'rules_running', default: false, null: false
    t.boolean 'rules_pending_run', default: false
    t.datetime 'env_initialized_on'
    t.jsonb 'settings', default: {}, null: false
    t.string 'phone_number'
    t.boolean 'mark_for_deletion', default: false
    t.string 'merge_type'
    t.integer 'shared_split', default: 0
    t.boolean 'include_shared_in_personal', default: false
    t.text 'actual_transaction_categories', default: [], array: true
    t.datetime 'activated_on'
    t.datetime 'mobile_first_sign_in'
    t.integer 'mobile_login_count', default: 0
    t.string 'frequently_used_categories', default: [], array: true
    t.jsonb 'push_settings', default: {}
    t.integer 'referral_link_id'
    t.integer 'coach_id'
    t.boolean 'do_not_email', default: false
    t.string 'first_name'
    t.string 'last_name'
    t.integer 'session_count'
    t.datetime 'verified_on'
    t.datetime 'mobile_verified_on'
    t.string 'mobile_type'
    t.integer 'age'
    t.string 'city'
    t.string 'state'
    t.string 'zip_code'
    t.string 'gender'
    t.string 'sourced_from'
    t.string 'sourced_from_specify'
    t.datetime 'received_churned_mailer_at'
    t.integer 'claimed_referral_count', default: 0, null: false
    t.datetime 'vip_enabled_at'
    t.string 'stripe_customer_id'
    t.boolean 'include_partner_budget_in_plan', default: false, null: false
    t.boolean 'personal_budget_viewable', default: false, null: false
    t.datetime 'concierge_enabled_at'
    t.text 'bill_name_blacklist', default: [], null: false, array: true
    t.datetime 'anniversary'
    t.datetime 'nv_sb_220_opt_out_at'
    t.datetime 'ca_ccpa_opt_out_at'
    t.datetime 'vip_expires_at'
    t.boolean 'power_user', default: false
    t.datetime 'delete_after'
    t.string 'tfr_setting', default: 'default', null: false
    t.boolean 'auto_split_shared_personal_transactions',
              default: false, null: false
    t.index %w[activated_on referral_link_id],
            name: 'index_users_on_activated_on_and_referral_link_id'
    t.index %w[activated_on], name: 'index_users_on_activated_on'
    t.index %w[coach_id], name: 'index_users_on_coach_id'
    t.index %w[delete_after], name: 'index_users_on_delete_after'
    t.index %w[do_not_email], name: 'index_users_on_do_not_email'
    t.index %w[email], name: 'index_users_on_email', unique: true
    t.index %w[merge_type], name: 'index_users_on_merge_type'
    t.index %w[mobile_first_sign_in],
            name: 'index_users_on_mobile_first_sign_in'
    t.index %w[phone_number], name: 'index_users_on_phone_number'
    t.index %w[received_churned_mailer_at],
            name: 'index_users_on_received_churned_mailer_at'
    t.index %w[referral_link_id], name: 'index_users_on_referral_link_id'
    t.index %w[reset_password_token],
            name: 'index_users_on_reset_password_token', unique: true
    t.index %w[rules_pending_run], name: 'index_users_on_rules_pending_run'
    t.index %w[rules_running], name: 'index_users_on_rules_running'
    t.index %w[settings], name: 'index_users_on_settings', using: :gin
    t.index %w[stripe_customer_id], name: 'index_users_on_stripe_customer_id'
    t.index %w[vip_expires_at], name: 'index_users_on_vip_expires_at'
  end

  create_table 'utm_campaigns', force: :cascade do |t|
    t.string 'common_name'
    t.string 'code'
    t.integer 'utm_source_id', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.text 'keywords', default: [], array: true
    t.string 'segment', default: 'organic'
    t.index %w[code], name: 'index_utm_campaigns_on_code'
    t.index %w[keywords], name: 'index_utm_campaigns_on_keywords'
    t.index %w[segment], name: 'index_utm_campaigns_on_segment'
    t.index %w[utm_source_id], name: 'index_utm_campaigns_on_utm_source_id'
  end

  create_table 'utm_media', force: :cascade do |t|
    t.string 'common_name'
    t.string 'code'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[code], name: 'index_utm_media_on_code'
  end

  create_table 'utm_records', force: :cascade do |t|
    t.string 'medium', null: false
    t.string 'source', null: false
    t.string 'campaign', null: false
    t.string 'term'
    t.string 'content'
    t.integer 'reportable_identity_id', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[campaign], name: 'index_utm_records_on_campaign'
    t.index %w[medium source campaign],
            name: 'index_utm_records_on_medium_and_source_and_campaign'
    t.index %w[medium], name: 'index_utm_records_on_medium'
    t.index %w[source], name: 'index_utm_records_on_source'
  end

  create_table 'utm_sources', force: :cascade do |t|
    t.string 'common_name'
    t.string 'code'
    t.integer 'utm_medium_id', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[code], name: 'index_utm_sources_on_code'
    t.index %w[utm_medium_id], name: 'index_utm_sources_on_utm_medium_id'
  end

  create_table 'vendor_data_change_logs', force: :cascade do |t|
    t.integer 'vendor_id', null: false
    t.integer 'transaction_id', null: false
    t.string 'original_category', null: false
    t.string 'updated_category', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[transaction_id],
            name: 'index_vendor_data_change_logs_on_transaction_id'
    t.index %w[vendor_id], name: 'index_vendor_data_change_logs_on_vendor_id'
  end

  create_table 'vendor_decision_data', force: :cascade do |t|
    t.jsonb 'data', default: '', null: false
    t.integer 'vendor_id'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[vendor_id], name: 'index_vendor_decision_data_on_vendor_id'
  end

  create_table 'vendor_matchers', force: :cascade do |t|
    t.string 'key'
    t.integer 'vendor_id'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.string 'category'
    t.string 'match_type', default: 'substring'
    t.boolean 'raised_for_review', default: false, null: false
    t.integer 'reviewer_id'
    t.datetime 'reviewed_on'
    t.integer 'originating_transaction_id'
    t.boolean 'active', default: true
    t.string 'amount_type', default: 'all'
    t.index %w[active], name: 'index_vendor_matchers_on_active'
    t.index %w[amount_type], name: 'index_vendor_matchers_on_amount_type'
    t.index %w[category], name: 'index_vendor_matchers_on_category'
    t.index %w[key], name: 'index_vendor_matchers_on_key'
    t.index %w[raised_for_review],
            name: 'index_vendor_matchers_on_raised_for_review'
    t.index %w[vendor_id], name: 'index_vendor_matchers_on_vendor_id'
  end

  create_table 'vendor_search_results', force: :cascade do |t|
    t.integer 'vendor_id'
    t.string 'source'
    t.integer 'position'
    t.jsonb 'result'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[vendor_id], name: 'index_vendor_search_results_on_vendor_id'
  end

  create_table 'vendors', force: :cascade do |t|
    t.string 'name'
    t.string 'city'
    t.string 'state'
    t.string 'country_code'
    t.string 'url'
    t.string 'industry'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.text 'notes'
    t.boolean 'active', default: false
    t.string 'category', default: 'other expense'
    t.boolean 'published', default: false, null: false
    t.string 'status'
    t.boolean 'recurring_bill', default: false
    t.boolean 'raised_for_review', default: false, null: false
    t.integer 'reviewer_id'
    t.datetime 'reviewed_on'
    t.integer 'originating_transaction_id'
    t.boolean 'not_derivable', default: false
    t.boolean 'raised_for_category_review', default: false
    t.boolean 'ignore_integrity_reviews', default: false
    t.index %w[active], name: 'index_vendors_on_active'
    t.index %w[category], name: 'index_vendors_on_category'
    t.index %w[name], name: 'index_vendors_on_name'
    t.index %w[not_derivable], name: 'index_vendors_on_not_derivable'
    t.index %w[published], name: 'index_vendors_on_published'
    t.index %w[raised_for_category_review],
            name: 'index_vendors_on_raised_for_category_review'
    t.index %w[raised_for_review], name: 'index_vendors_on_raised_for_review'
    t.index %w[recurring_bill], name: 'index_vendors_on_recurring_bill'
  end

  create_table 'versions', force: :cascade do |t|
    t.string 'item_type', null: false
    t.integer 'item_id', null: false
    t.string 'event', null: false
    t.string 'whodunnit'
    t.text 'object'
    t.datetime 'created_at'
  end

  create_table 'view_budget_requests', force: :cascade do |t|
    t.integer 'requester_id', null: false
    t.integer 'user_id', null: false
    t.string 'status', default: 'pending', null: false
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
    t.index %w[user_id], name: 'index_view_budget_requests_on_user_id'
  end

  create_table 'webhook_records', force: :cascade do |t|
    t.jsonb 'params'
    t.string 'source'
    t.datetime 'created_at', null: false
    t.datetime 'updated_at', null: false
  end
end
