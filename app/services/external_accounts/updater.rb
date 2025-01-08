module ExternalAccounts
  class Updater
    attr_reader :obj

    def self.enqueue_for_update
      ExternalAccount
        .where(linked: true)
        .not_deleted
        .pluck(:id)
        .map do |id|
          ExternalAccounts::UpdateJob.perform_later(external_account_id: id)
        end
    end

    def initialize(external_account:)
      @obj = external_account
    end

    def update
      balance_changed = false
      next_due_date_changed = false

      return false unless data.present?

      if account_data.balances.current.nil?
        ErrorLog.create(
          location: "#{self.class}#update",
          message: 'Received nil current balance for external account',
          data: {
            external_account_id: obj.id,
            plaid_response: data
          },
          source: obj,
          no_notify: true
        )

        return false
      end
      updated_balance_in_cents = account_data.balances.current * 100
      updated_last_statement_balance_in_cents =
        data.last_statement_balance.to_f * 100

      balance_changed =
        obj.balance_in_cents != updated_balance_in_cents ||
        obj.last_statement_balance_in_cents !=
        updated_last_statement_balance_in_cents

      obj.last_statement_balance_in_cents =
        updated_last_statement_balance_in_cents
      obj.balance_in_cents = updated_balance_in_cents

      if account_data.balances&.limit
        obj.limit_in_cents = account_data.balances.limit * 100
      end
      if data.next_payment_due_date
        next_due_date_changed =
          obj.next_payment_due_date != data.next_payment_due_date
        obj.next_payment_due_date = data.next_payment_due_date
      end
      obj.is_overdue = data.is_overdue unless data.is_overdue.nil?
      if data.last_payment_amount
        obj.last_payment_amount_in_cents = data.last_payment_amount * 100
      end
      obj.last_payment_date = data.last_payment_date
      if data.minimum_payment_amount
        obj.minimum_payment_amount_in_cents = data.minimum_payment_amount * 100
      end

      if apr_data.apr_percentage
        obj.apr_percentage_x_100 = apr_data.apr_percentage * 100
      end
      obj.apr_type = apr_data.apr_type if apr_data.apr_type
      if apr_data.balance_subject_to_apr
        obj.balance_in_cents_subject_to_apr =
          apr_data.balance_subject_to_apr * 100
      end
      if apr_data.interest_charge_amount
        obj.interest_charge_amount_in_cents =
          apr_data.interest_charge_amount * 100
      end

      obj.last_data_update_at = Time.current
      obj.save

      if (next_due_date_changed || balance_changed) &&
         obj.bills.not_deleted.present?
        Bills::CreditCardPaymentUpserter.new(bill: obj.bills.not_deleted.last)
                                        .process
      end

      obj
    end

    def details
      return @details if @details

      begin
        @details ||=
          PlaidApi::Liabilities
          .new(keyset: 'zeta')
          .retrieve(access_token: obj.plaid_access_token)
      rescue Plaid::ApiError => e
        error = PlaidApi::ApiError.new(error: e)
        obj.flag_unlinked if error.unlinked?
        OpenStruct.new
      end
    end

    def account_data
      @account_data ||=
        if details.accounts
          details.accounts.select { |a| a.account_id == obj.plaid_id }.first
        else
          OpenStruct.new
        end
    end

    def apr_data
      @apr_data ||= data.aprs[0] || OpenStruct.new
    end

    def data
      @data ||=
        (details&.liabilities&.credit || []).select do |a|
          a.account_id == obj.plaid_id
        end.first
    end
  end
end
