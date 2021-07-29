module Kpis
  class DashboardData < Base
    attr_reader :range_start, :range_end

    def initialize(range_start:, range_end:)
      @range_start = range_start
      @range_end = range_end
    end

    def present
      {
        apps_started_ct: apps_started.count,
        apps_submitted_ct: apps_submitted.count,
        apps_approved_ct: apps_approved.count,
        apps_rejected_ct: apps_rejected.count,
        apps_manually_reviewed_ct: apps_manually_reviewed.count,
        cards_created_ct: cards_created.count,
        card_spend_value: card_spend_value,
        active_accounts_ct: active_accounts.count,
        currently_funded_account_ct: currently_funded_accounts.count,
        currently_funded_account_perc: currently_funded_accounts_perc,
        total_account_value: total_account_value,
        total_debit_transaction_value: total_debit_transaction_value,
        baas_interchange_in_cents: baas_interchange_in_cents,
        baas_app_fees_in_cents: baas_app_fees_in_cents,
        baas_account_fees_in_cents: baas_account_fees_in_cents,
        baas_card_fees_in_cents: baas_card_fees_in_cents
      }
    end

    # Account Application Metrics
    def apps_started
      User.where(user_type: 'primary', created_at: range_start..range_end)
    end

    def apps_submitted
      @apps_submitted ||=
        AccountApplication.not_demo.where(created_at: range_start..range_end)
    end

    def apps_approved
      apps_submitted.where(status: Treasury::Utils::APPROVED_STATUS)
    end

    def apps_rejected
      apps_submitted.where(status: Treasury::Utils::REJECTED_STATUS)
    end

    def apps_manually_reviewed
      apps_submitted.where(status: Treasury::Utils::MANUAL_REVIEW)
    end

    # Cards Metrics
    def cards_created
      @cards_created ||= Card.not_demo.where(created_at: range_start..range_end)
    end

    def card_spend_value
      @card_spend_value ||=
        trans_in_range.from_card.sum(:amount_in_cents).to_i.abs
    end

    # Accounts Metrics
    def active_accounts
      @active_accounts ||= Account.not_demo
    end

    def currently_funded_accounts
      @currently_funded_accounts ||=
        active_accounts.where('last_current_balance > 0')
    end

    def currently_funded_accounts_perc
      return 0 unless currently_funded_accounts.count > 0
      (
        '%.2f' %
          ((currently_funded_accounts.count.to_f / active_accounts.count) * 100)
      ).to_f
    end

    def total_account_value
      Account.sum(:last_current_balance)
    end

    # Transaction Metrics
    def trans_in_range
      @trans_in_range ||=
        Tran.real.where(occurred_at: range_start..range_end).debit
    end

    def total_debit_transaction_value
      @total_debit_transaction_value ||=
        trans_in_range.not_hold.sum(:amount_in_cents).to_i.abs
    end

    # BAAS metrics
    def baas_app_fees_in_cents
      apps_submitted.count * FEE_PER_APP_IN_CENTS
    end

    def baas_account_fees_in_cents
      active_accounts.count * FEE_PER_ACCOUNT_IN_CENTS
    end

    def baas_card_fees_in_cents
      cards_created.count * FEE_PER_CARD_IN_CENTS
    end

    def baas_interchange_in_cents
      (
        trans_in_range.from_card.debit.sum(:amount_in_cents).to_i.abs *
          INTERCHANGE_RATE
      ).to_i
    end
  end
end
