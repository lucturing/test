# DEPRECATED: Retaining as reference for future account migrations

module FboMigration
  class FundsTransferCalculator
    delegate :available_balance, to: :account

    def self.for(account)
      new(account: account)
    end

    def initialize(account:)
      @account = account
    end

    def total_to_transfer
      [available_balance - to_hold_back_total, 0].max
    end

    def paysomeone_ach_total
      @paysomeone_ach_total ||= outstanding_paysomeone_ach.sum(:amount_in_cents)
    end

    def paysomeone_check_total
      @paysomeone_check_total ||=
        outstanding_paysomeone_checks.sum(:amount_in_cents)
    end

    def transfer_total
      @transfer_total ||= outstanding_transfers.sum(:amount_in_cents)
    end

    def bank_hold_total
      @bank_hold_total ||=
        transfers_on_hold.sum(:amount_in_cents) +
          check_deposits_on_hold.sum(:amount_in_cents)
    end

    def outstanding_paysomeone_checks
      @outstanding_paysomeone_checks ||=
        account.bill_payments.unpaid.not_canceled.where(
          context: PaySomeone::Query::BILL_CONTEXT
        )
    end

    def outstanding_paysomeone_ach
      @outstanding_paysomeone_ach ||=
        outgoing_transfers_in_progress.where(
          context: PaySomeone::Query::CONTEXT
        )
    end

    def outstanding_transfers
      @outstanding_transfers ||=
        outgoing_transfers_in_progress.where.not(
          context: PaySomeone::Query::CONTEXT
        )
    end

    private

    attr_reader :account

    def outgoing_transfers_in_progress
      @outgoing_transfers_in_progress ||=
        account
          .transfers_from
          .where(transaction_appeared_at: nil)
          .where('process_on <= ?', 1.day.from_now)
          .where.not(status: Transfer::FAILED_STATUSES)
    end

    def to_hold_back_total
      paysomeone_ach_total + paysomeone_check_total + transfer_total
    end

    def transfers_on_hold
      @transfers_on_hold ||=
        Transfer.external_for_account_on_hold(account: account)
    end

    def check_deposits_on_hold
      account
        .check_deposits
        .where('completion_estimate >= ?', Date.current)
        .where(tp_status: %w[pending submitted sent])
    end
  end
end
