module FboMigration
  class Presenter
    REQUIRES_OPT_IN = 'requires_opt_in'

    def self.present(user, errors: [])
      new(user: user, errors: errors).present
    end

    def initialize(user:, errors: [])
      @user = user
      @errors = errors
    end

    def present
      if migration&.opt_in_complete? && fbo_account.present?
        OpenStruct.new(
          user: user,
          errors: formatted_errors,
          status: migration.status,
          settings: settings,
          funds_transfer: funds_transfer
        )
      else
        OpenStruct.new(
          user: user,
          errors: formatted_errors,
          status:
            migration&.opt_in_complete? ? migration.status : REQUIRES_OPT_IN,
          settings:
            OpenStruct.new(
              goal_count: 0,
              bill_count: 0,
              has_custom_rules: false
            ),
          funds_transfer:
            OpenStruct.new(
              counterparty_count: 0,
              checks: [],
              ach: [],
              transfers: [],
              outstanding_partner_transfers: [],
              moved_partner_transfers: [],
              available_account_balance: 0,
              checks_total: 0,
              payments_total: 0,
              bank_hold_total: 0,
              total: 0
            )
        )
      end
    end

    private

    attr_reader :user, :errors

    def formatted_errors
      errors.map { |message| error_response(message) }
    end

    def error_response(message)
      { path: %w[attributes migration], message: message }
    end

    def settings
      OpenStruct.new(
        goal_count: miser_account.goals.active.count,
        bill_count: miser_account.bills.active.count,
        has_custom_rules:
          miser_account.rules.any? || user.categories.custom.any?
      )
    end

    def funds_transfer
      OpenStruct.new(
        counterparty_count: unmigrated_counterparty_count,
        checks: funding_calculator.outstanding_paysomeone_checks,
        ach: funding_calculator.outstanding_paysomeone_ach,
        transfers: transfers_to_move,
        outstanding_partner_transfers: partner_transfers_to_move,
        moved_partner_transfers: moved_partner_transfers,
        available_account_balance: funding_calculator.available_balance,
        checks_total: funding_calculator.paysomeone_check_total,
        payments_total: funding_calculator.paysomeone_ach_total,
        transfer_total: funding_calculator.transfer_total,
        bank_hold_total: funding_calculator.bank_hold_total,
        total: funding_calculator.total_to_transfer
      )
    end

    def unmigrated_counterparty_count
      user
        .counterparties
        .joins(:external_keys)
        .having(
          "COUNT(external_keys.id) FILTER (WHERE client = '#{Vault::Client::TP_FBO_KEY}') < 1"
        )
        .group('counterparties.id')
        .count
        .values
        .length
    end

    def funding_calculator
      @funding_calculator ||=
        FboMigration::FundsTransferCalculator.for(miser_account)
    end

    def fbo_account
      @fbo_account ||= user.accounts.fbo.first
    end

    def miser_account
      @miser_account ||= user.accounts.miser.first
    end

    def migration
      @migration ||= user.fbo_pending_migration
    end

    def transfers_to_move
      miser_account
        .transfers_from
        .where.not(context: PaySomeone::Query::CONTEXT)
        .where('process_on > ?', Date.current)
        .where(creator: user)
    end

    def partner_transfers_to_move
      miser_account
        .transfers_from
        .not_canceled
        .where.not(context: PaySomeone::Query::CONTEXT)
        .where('process_on > ?', Date.current)
        .where(creator: user.partner)
    end

    def moved_partner_transfers
      fbo_account
        .transfers_from
        .joins(:migrated_from)
        .where.not(context: PaySomeone::Query::CONTEXT)
        .where(creator: user.partner)
    end
  end
end
