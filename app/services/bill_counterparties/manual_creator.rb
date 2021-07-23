module BillCounterparties
  class ManualCreator
    attr_reader :errors

    def initialize
      @errors = []
    end

    def create(params:, user:, account:)
      @account = account
      @user = user
      @data = OpenStruct.new(params)

      set_error('user', 'must be present') unless user.present?
      set_error('account', 'must be present') unless account.present?
      unless account.user_ids.include?(user.id)
        set_error('user', 'must have access to the account specified')
      end

      return nil if errors.present?

      bcp.save

      unless bcp.persisted?
        bcp
          .errors
          .messages
          .map do |attr, val|
            @errors << { field: attr.to_s, error: val.join(', ') }
          end
        return nil
      end

      register_in_tp if bcp.activatable?

      bcp
    end

    def bcp
      @bcp ||=
        BillCounterparty.new(
          account: account,
          creator: user,
          name: data.name,
          street_address_1: data.street_address_1,
          street_address_2: data.street_address_2,
          city: data.city,
          state: data.state,
          zipcode: data.zipcode,
          external_account_id: data.external_account_id,
          payment_method: data.payment_method || 'check',
          email: data.email
        )
    end

    private

    attr_reader :account, :user, :data

    def set_error(field, value)
      @errors << { field: field, error: value }
    end

    def register_in_tp
      response =
        bcp.vault_client.bill_counterparty_api.create(
          params: bcp.tp_registration_params
        )

      if response.data&.id.present?
        bcp.update(tp_id: response.data.id, tp_registered_at: Time.now.utc)
      else
        set_error('name', 'Could not be registered as a bill merchant')
        bcp.destroy
      end
    end
  end
end
