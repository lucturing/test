# == Schema Information
#
# Table name: accounts
#
#  id                                        :bigint           not null, primary key
#  account_number_archive                    :string
#  account_type                              :string           default("joint"), not null
#  ach_trusted_at                            :datetime
#  bank_client                               :string           default("miser"), not null
#  bill_reserve_target_in_cents              :integer          default(0), not null
#  bill_reserve_window_days                  :integer          default(14), not null
#  cards_issued_at                           :datetime
#  category                                  :string           default("checking"), not null
#  close_requested_at                        :datetime
#  close_requester_type                      :string
#  closed_at                                 :datetime
#  closed_for_fraud                          :boolean          default(FALSE), not null
#  closer_type                               :string
#  closure_initiated_by                      :string
#  closure_reason                            :string
#  closure_workflow                          :string           default("standard")
#  consecutive_overdraft_days                :integer          default(0), not null
#  consecutive_zero_balance_days             :integer          default(0), not null
#  default_interest_rate                     :decimal(5, 5)    default(0.006), not null
#  demo                                      :boolean          default(FALSE), not null
#  deprecated_enabled_bank_features          :text             default([]), not null, is an Array
#  environment_setup_at                      :datetime
#  first_ach_deposit_available_at            :datetime
#  first_ach_deposit_posted_at               :datetime
#  first_ach_deposit_processed_at            :datetime
#  first_debited_at                          :datetime
#  first_direct_deposit_at                   :datetime
#  first_transaction_at                      :datetime
#  first_transfer_scheduled_at               :datetime
#  forex_exempt                              :boolean          default(FALSE), not null
#  funding_transfer_completed                :boolean          default(FALSE)
#  initially_funded_at                       :datetime
#  interest_disabled_at                      :datetime
#  interest_eligible                         :boolean          default(TRUE), not null
#  last_available_balance                    :integer          default(0), not null
#  last_balance_updates_at                   :datetime
#  last_current_balance                      :integer          default(0), not null
#  last_transaction_posted_at                :datetime
#  last_updated_at                           :datetime
#  lock_reason                               :text
#  lock_type                                 :string
#  mask                                      :integer
#  name                                      :string
#  nickname                                  :string           default("Available to Spend"), not null
#  notification_meta                         :jsonb            not null
#  pause_source_updates                      :boolean          default(FALSE)
#  possible_close_date                       :date
#  product_code                              :string           default("personal_checking"), not null
#  qualified_for_referral_full_conversion_at :datetime
#  risk_score                                :string           default("standard"), not null
#  risk_score_admin_override                 :boolean          default(FALSE), not null
#  rolling_avg_available_amount_in_cents     :integer
#  routing_number_archive                    :string
#  status                                    :string           not null
#  tier                                      :string
#  tp_funded                                 :boolean
#  tp_locked                                 :boolean
#  tp_type                                   :string
#  virtual_cards_issued_at                   :datetime
#  zeta_locked_at                            :datetime
#  zeta_pay_eligible                         :boolean          default(FALSE), not null
#  created_at                                :datetime
#  updated_at                                :datetime
#  account_application_id                    :integer          not null
#  bank_id                                   :integer
#  close_requester_id                        :integer
#  closer_id                                 :integer
#  funding_transfer_id                       :integer
#  pod_id                                    :integer
#  tp_id                                     :string           not null
#
# Indexes
#
#  index_accounts_on_account_application_id      (account_application_id)
#  index_accounts_on_bank_id                     (bank_id)
#  index_accounts_on_cards_issued_at             (cards_issued_at)
#  index_accounts_on_close_requested_at          (close_requested_at)
#  index_accounts_on_closed_at                   (closed_at)
#  index_accounts_on_closed_for_fraud            (closed_for_fraud)
#  index_accounts_on_consecutive_overdraft_days  (consecutive_overdraft_days)
#  index_accounts_on_demo                        (demo)
#  index_accounts_on_first_debited_at            (first_debited_at)
#  index_accounts_on_first_transaction_at        (first_transaction_at)
#  index_accounts_on_last_updated_at             (last_updated_at)
#  index_accounts_on_lock_type                   (lock_type)
#  index_accounts_on_pod_id                      (pod_id)
#  index_accounts_on_risk_score                  (risk_score)
#  index_accounts_on_tier                        (tier)
#  index_accounts_on_tp_id                       (tp_id) UNIQUE
#  index_accounts_on_zeta_locked_at              (zeta_locked_at)
#

FactoryBot.define do
  factory :account do
    transient do
      owners { [] }
      include_tp_owner_ids { false }
    end
    name { users.first&.name }
    sequence :tp_id do |n|
      "tp_#{n}"
    end
    status { 'open' }
    mask { 1111 }
    bank_client { Vault::Client::TP_FBO_KEY }
    skip_environment_setup { true }
    tp_type { 'checking' }
    team { create :team }
    pod { create :pod }

    trait :without_features do
      after(:create) { |a| a.bank_features.map(&:disable!) }
    end

    trait :with_limits do
      after(:create) do |a|
        Limits::Upserter.new(limited_object: a).process
        a.reload
      end
    end

    trait :without_team do
      team { nil }
    end

    trait :without_pod do
      pod { nil }
    end

    trait :joint do
      account_type { Account::JOINT_TYPE }
    end

    trait :individual do
      account_type { Account::INDIVIDUAL_TYPE }
    end

    trait :zeta_pay_eligible do
      zeta_pay_eligible { true }
    end

    trait :vip do
      after(:create) do |a|
        a.monthly_account_snapshots.create(
          dd_payroll: true,
          month: Date.today.month,
          year: Date.today.year
        )
      end
    end

    bank do
      Bank.find_or_initialize_by(bank_client: Vault::Client::TP_FBO_KEY) do |b|
        unless b.persisted?
          b.update(
            name: 'Piermont Bank',
            physical_cards: true,
            virtual_cards: true,
            mrdc: true,
            wires: true,
            billpay_ach: true,
            billpay_auto: true,
            check_issue: true,
            standard_day_ach_debit_limit: 1_000_000,
            standard_day_ach_credit_limit: 1_000_000,
            standard_day_check_issue_limit: 1_000_000,
            standard_day_mrdc_limit: 10_000_00,
            standard_day_wire_limit: 1_000_000,
            standard_day_physical_card_limit: 1_000_000,
            standard_day_virtual_card_limit: 1_000_000,
            standard_week_ach_debit_limit: 2_000_000,
            standard_week_ach_credit_limit: 2_000_000,
            standard_week_check_issue_limit: 1_000_000,
            standard_week_mrdc_limit: 1_000_000,
            standard_week_wire_limit: 1_000_000,
            standard_month_ach_debit_limit: 5_000_000,
            standard_month_ach_credit_limit: 5_000_000,
            standard_month_check_issue_limit: 1_000_000,
            standard_month_mrdc_limit: 1_000_000,
            standard_month_wire_limit: 1_000_000,
            min_day_automation_ach_credit_limit: 4_000_000,
            min_week_automation_ach_credit_limit: 8_000_000,
            min_month_automation_ach_credit_limit: 16_000_000,
            standard_day_automation_ach_credit_limit: 1_000_000,
            standard_week_automation_ach_credit_limit: 2_000_000,
            standard_month_automation_ach_credit_limit: 4_000_000
          )
        end
      end
    end

    after(:build) do |a, e|
      unless a.account_application.present?
        owners =
          if e.owners.present?
            e.owners
          else
            u = create(:user)
            p = create(:user)
            [u, p]
          end
        a.account_application =
          create(:account_application, bank_client: a.bank_client)
        owners.map do |u|
          a.account_application.person_applications <<
            create(:person_application, user: u, submitted_at: Time.current)
        end
        a.account_application.save
      end
    end

    after(:create) do |a, e|
      a
        .account_application
        .users
        .map do |owner|
          Accounts::OwnerAssigner.new(
            account: a,
            user: owner,
            async_owner_sync: true
          ).process
          if e.include_tp_owner_ids
            owner.account_ownerships.update_all(tp_owner_id: SecureRandom.hex)
          end
          if a.team.present?
            a.team.members << owner

            # Default to all notifications opted-in since specs assume it
            a.team.team_memberships.update_all(
              push_balance_updates: true,
              push_partner_alerts: true,
              push_new_charges: true
            )
          end
        end
      Accounts::FeatureGate::Updater.new(account: a).process
      a.reload
      a.bank_features.map(&:enable!)
    end

    trait :miser do
      bank_client { Vault::Client::TP_MISER_KEY }

      bank do
        Bank.find_or_initialize_by(
          bank_client: Vault::Client::TP_MISER_KEY
        ) do |b|
          unless b.persisted?
            b.update(
              name: 'LendingClub Bank',
              physical_cards: true,
              virtual_cards: false,
              mrdc: true,
              wires: false,
              standard_day_ach_debit_limit: 1_000_000,
              standard_day_ach_credit_limit: 1_000_000,
              standard_day_mrdc_limit: 25_000_000,
              standard_day_wire_limit: 1_000_000,
              standard_week_ach_debit_limit: 1_000_000,
              standard_week_ach_credit_limit: 1_000_000,
              standard_week_mrdc_limit: 100_000_000,
              standard_week_wire_limit: 1_000_000,
              standard_month_ach_debit_limit: 1_000_000,
              standard_month_ach_credit_limit: 1_000_000,
              standard_month_mrdc_limit: 100_000_000,
              standard_month_wire_limit: 1_000_000
            )
          end
        end
      end
    end
  end
end
