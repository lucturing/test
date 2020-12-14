module ExternalAccounts
  class LiabilityUpdater
    attr_reader :external_account

    delegate :plaid_access_token, :plaid_id, to: :external_account

    def self.enqueue_for_update
      ExternalAccount.where(linked: true).not_deleted.pluck(:id).map do |id|
        ExternalAccounts::UpdateJob.perform_later(external_account_id: id)
      end
    end

    def initialize(external_account:)
      @external_account = external_account
    end

    def update
      if account_data.keys.present?
        external_account.update(
          balance_in_cents: account_data['balances']['current'] * 100,
          limit_in_cents:
            if account_data['balances']['limit']
              account_data['balances']['limit'] * 100
            else
              0
            end
        )
      end

      if liability_data.keys.present?
        external_account.update(
          is_overdue: liability_data['is_overdue'],
          last_payment_amount_in_cents:
            liability_data['last_payment_amount'] * 100,
          last_payment_date: liability_data['last_payment_date'],
          last_statement_balance_in_cents:
            liability_data['last_statement_balance'] * 100,
          minimum_payment_amount_in_cents:
            liability_data['minimum_payment_amount'] * 100,
          next_payment_due_date: liability_data['next_payment_due_date']
        )

        apr_data = liability_data['aprs'][0] || {}
        if apr_data.keys.present?
          external_account.update(
            apr_percentage_x_100:
              if apr_data['apr_percentage']
                apr_data['apr_percentage'] * 100
              else
                external_account.apr_percentage_x_100
              end,
            apr_type: apr_data['apr_type'] || external_account.apr_type,
            balance_in_cents_subject_to_apr:
              if apr_data['balance_subject_to_apr']
                apr_data['balance_subject_to_apr'] * 100
              else
                external_account.balance_in_cents_subject_to_apr
              end,
            interest_charge_amount_in_cents:
              if apr_data['interest_charge_amount']
                apr_data['interest_charge_amount'] * 100
              else
                external_account.interest_charge_amount_in_cents
              end
          )
        end
      end

      external_account
    end

    def details
      @details ||=
        PlaidApi::Liabilities.new.retrieve(access_token: plaid_access_token)
    end

    def account_data
      @account_data ||=
        if details['accounts']
          details['accounts'].select { |a| a['account_id'] == plaid_id }.first
        else
          {}
        end
    end

    def liability_data
      @liability_data ||=
        if details.dig('liabilities', 'credit')
          details.dig('liabilities', 'credit').select do |a|
            a['account_id'] == plaid_id
          end.first
        else
          {}
        end
    end
  end
end
