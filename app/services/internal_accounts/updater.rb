module InternalAccounts
  class Updater
    attr_reader :account, :data

    delegate :current_balance, :available_balance, to: :data

    def initialize(internal_account:)
      @account = internal_account
    end

    def balance_data
      @data ||=
        if HiddenTemple::Client.online?
          HiddenTemple::Account.new(account: account).fetch_balances
        else
          account.vault_client.account_api.get(id: account.external_id)&.data
        end
    end

    def trans_data(from: 48.hours.ago, to: nil)
      @trans_data ||=
        Accounts::TransactionsFetcher
          .new(
            account:
              OpenStruct.new(
                tp_id: account.external_id,
                vault_client: internal_account.vault_client
              )
          )
          .fetch(from: from, to: to)
    end

    def process
      update_balances
      sync_trans
    end

    def update_balances
      if balance_data && balance_data.to_h.has_key?(:available_balance) &&
           balance_data.available_balance != nil
        new_available = (BigDecimal(data.available_balance) * 100).to_i
        new_current = (BigDecimal(data.current_balance) * 100).to_i

        account.update(
          last_available_balance_in_cents: new_available,
          last_current_balance_in_cents: new_current,
          balances_updated_at: Time.current
        )
      end
    end

    def sync_trans
      trans_data.map do |data|
        d = OpenStruct.new(data)
        iat = InternalAccountTran.find_by(external_id: d.external_id)
        next if iat

        begin
          InternalAccountTran.create(
            internal_account: internal_account,
            trace_id: data.trace_id,
            account_balance_in_cents: (igDecimal(data.balance) * 100).to_i,
            amount_in_cents: (BigDecimal(data.amount) * 100).to_i,
            check_number: data.check_number,
            date: data.date,
            desc: data.desc,
            extended_timestamp: data.extended_timestamp,
            external_type: data.type,
            fingerprint: data.fingerprint,
            summary: data.summary,
            ach_id: data.ach_id,
            billpay_payment_id: data.billpay_payment_id,
            book_id: data.book_id,
            check_id: data.check_id,
            wire_id: data.wire_id,
            type_source: data.type_source,
            related_transfer_ids: data.related_transfer_ids || []
          )
        rescue ActiveRecord::RecordNotUnique
          next
        end
      end
    end
  end
end
