module BillCounterparties
  class ManualCreator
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
      if d.state.length > 2
        set_error('state', 'must be the 2 letter abbreviation')
      end
      unless d.street_address_1.present?
        set_error('street_address_1', 'must be present')
      end
      set_error('city', 'must be present') unless d.city.present?
      set_error('state', 'must be present') unless d.state.present?
      set_error('zipcode', 'must be present') unless d.zipcode.present?

      return nil if errors.present?

      @bcp =
        BillCounterparty.new(
          account: account,
          creator: user,
          name: d.name,
          street_address_1: d.street_address_1,
          street_address_2: d.street_address_2,
          city: d.city,
          state: d.state,
          zipcode: d.zipcode,
          external_account_id: d.external_account_id,
          payment_method: d.payment_method || 'check'
        )

      bcp.save

      unless bcp.persisted?
        bcp.errors.messages.map do |attr, val|
          @errors << { field: attr.to_s, error: val.join(', ') }
        end
        return nil
      end

      response = Treasury::BillCounterparty.new.create(params: tp_params)

      if response.data&.id.present?
        bcp.update(tp_id: response.data.id, tp_registered_at: Time.now.utc)
      else
        set_error('name', 'Could not be registered as a bill merchant')
        bcp.destroy
      end

      bcp
    end

    def tp_params
      {
        name: bcp.name,
        account_id: bcp.account.tp_id,
        address: {
          street_line_1: bcp.street_address_1,
          street_line_2: bcp.street_address_2,
          city: bcp.city,
          state: bcp.state,
          postal_code: bcp.zipcode
        }
      }
    end
  end
end
