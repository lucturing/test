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

    def trans_data(from:, to: nil)
      @trans_data ||=
        Accounts::TransactionsFetcher
          .new(
            account:
              OpenStruct.new(
                tp_id: account.external_id,
                vault_client: account.vault_client
              )
          )
          .fetch(from: from, to: to)
    end

    def process(from: 48.hours.ago, to: nil)
      update_balances
      sync_trans(from: from, to: to)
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

    def sync_trans(from:, to: nil)
      trans_data(from: from, to: to).map do |data|
        d = OpenStruct.new(data)
        iat = InternalAccountTran.find_by(external_id: d.id)
        next if iat

        begin
          InternalAccountTran.create(
            external_id: d.id,
            internal_account: account,
            trace_id: d.trace_id,
            account_balance_in_cents:
              d.balance ? (BigDecimal(d.balance) * 100).to_i : nil,
            amount_in_cents: (BigDecimal(d.amount) * 100).to_i,
            check_number: d.check_number,
            date: d.date,
            desc: d.desc,
            extended_timestamp: d.extended_timestamp,
            external_type: d.type,
            fingerprint: d.fingerprint,
            summary: d.summary,
            ach_id: d.ach_id,
            billpay_payment_id: d.billpay_payment_id,
            book_id: d.book_id,
            check_id: d.check_id,
            wire_id: d.wire_id,
            type_source: d.type_source,
            related_transfer_ids: d.related_transfer_ids || []
          )
        rescue ActiveRecord::RecordNotUnique
          next
        end
      end
    end
  end
end
