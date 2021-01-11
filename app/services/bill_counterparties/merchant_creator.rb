module BillCounterparties
  class MerchantCreator
    attr_reader :errors, :bcp

    def initialize
      @errors = []
    end

    def set_error(field, value)
      @errors << { field: field, error: value }
    end

    def create(params:, user:, account:)
      set_error('user', 'must be present') unless user.present?
      set_error('account', 'must be present') unless account.present?
      unless account.user_ids.include?(user.id)
        set_error('user', 'must have access to the account specified')
      end

      d = OpenStruct.new(params)

      set_error('name', 'must be present') unless d.name.present?
      unless d.merchant_code.present?
        set_error('merchant_code', 'must be included')
      end

      return nil if errors.present?

      @bcp =
        BillCounterparty.new(
          account: account,
          creator: user,
          name: d.name,
          external_account_id: d.external_account_id,
          payment_method: d.payment_method
        )

      bcp.save

      unless bcp.persisted?
        bcp.errors.messages.map do |attr, val|
          @errors << { field: attr.to_s, error: val.join(', ') }
        end
        return nil
      end

      if bcp.activatable?
        response =
          Treasury::BillCounterparty.new.create(
            params: {
              name: bcp.name,
              account_id: bcp.account.tp_id,
              merchant_code: d.merchant_code
            }
          )

        if response.data&.id.present?
          bcp.update(tp_id: response.data.id, tp_registered_at: Time.now.utc)
        else
          set_error('name', 'Could not be registered as a bill merchant')
          bcp.destroy
        end
      end

      bcp
    end
  end
end
