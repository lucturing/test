module Treasury
  class Counterparty < Base
    RESOURCE = '/counterparty'
    attr_accessor :ach, :name_on_account

    def initialize(ach: nil, name_on_account: nil)
      @ach = ach
      @name_on_account = name_on_account
    end

    def retrieve(id:)
      response = client.get(resource: RESOURCE + "/#{id}")
      response.data
    end

    def valid_for_create?
      unless ach.present? && ach&.keys.present? && name_on_account.present?
        return false
      end
      required_ach_fields = %w[account account_type routing]
      valid = true
      required_ach_fields.map do |field|
        unless ach.keys.map(&:to_s).include?(field) &&
                 ach.with_indifferent_access[field.to_s].present?
          valid = false
        end
      end
      valid
    end

    def create
      ach_data = OpenStruct.new(ach)
      response =
        client.post(
          resource: RESOURCE,
          data: {
            name_on_account: name_on_account,
            ach: {
              account_number: (ach_data.account || ach_data.account_number),
              routing_number: (ach_data.routing || ach_data.routing_number),
              account_type: ach_data.account_type
            }
          }
        )
      response&.data
    end
  end
end
