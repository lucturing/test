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

      return false unless data.to_h.keys.present?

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
      obj.is_overdue = data.is_overdue if data.is_overdue != nil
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
      rescue Plaid::ItemError, Plaid::InvalidInputError
        obj.flag_unlinked if obj.linked?
        return {}
      end
    end

    def account_data
      @account_data ||=
        OpenStruct.new(
          if details['accounts']
            details['accounts'].select { |a| a['account_id'] == obj.plaid_id }
              .first
          else
            {}
          end
        )
    end

    def apr_data
      @apr_data ||= OpenStruct.new(data['aprs'][0] || {})
    end

    def data
      sleep(1) if details.nil? || (details['accounts'] || []).empty? # yes, literally wait a second b/c Plaid's a pain in the ass
      return {} unless details.dig('liabilities', 'credit').present?

      @data ||=
        OpenStruct.new(
          details
            .dig('liabilities', 'credit')
            .select { |a| a['account_id'] == obj.plaid_id }
            .first
        )
    end
  end
end
