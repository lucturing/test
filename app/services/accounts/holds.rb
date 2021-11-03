module Accounts
  class Holds
    attr_reader :account, :holds

    def initialize(account:)
      @account = account
      @holds = []
    end

    def refresh
      return unless account.miser?

      # delete all previous holds
      account.trans.pending.miser_merchant_holds.destroy_all

      response =
        if HiddenTemple::Client.online?
          HiddenTemple::ActiveHolds.new(id: account.tp_id).retrieve
        else
          account.vault_client.merchant_hold_api.get(id: account.tp_id)
        end

      # generate new holds
      return unless response&.data
      if response.data.error.to_s.length > 0 ||
           (response.data.holds || []).empty?
        return
      end

      response
        .data
        .holds
        .map(&:with_indifferent_access)
        .map do |hold|
          compound_key =
            Base64.encode64(
              "#{hold[:desc]}-#{hold[:created_at]}-#{hold[:amount]}"
            )
          begin
            tx =
              account.trans.create(
                pending: true,
                amount_in_cents:
                  to_debit_amount(float_str_to_cents_int(hold[:amount])),
                description: hold[:desc],
                name: hold[:desc],
                occurred_at: hold[:created_at],
                merchant_hold_expires_at: hold[:expires_at],
                tp_id: compound_key,
                type_source: 'card',
                code: 'miser_merchant_hold'
              )
            holds << tx
          rescue ActiveRecord::RecordNotUnique
            next
          end
        end
    end

    def to_debit_amount(amt)
      amt.to_i.abs * -1
    end

    def float_str_to_cents_int(amt)
      (BigDecimal(amt) * 100).to_i
    end
  end
end
