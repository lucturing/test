class Types::CounterpartyType < Types::BaseObject
  implements Types::Interface::Model
  field :account_type, String, null: true
  field :account_id, String, null: true
  field :creator, Types::UserType, null: true
  field :zeta_context, String, null: true, method: :context
  field :email, String, null: true
  field :mask, String, null: true
  field :name, String, null: true
  def name
    @object.name || 'My Account'
  end
  field :payment_method, String, null: true

  field :account_number, String, null: true
  def account_number
    if (defined?(current_admin) && current_admin.present?) ||
         current_user&.id == @object.creator_id
      @object.account_number
    else
      nil
    end
  end

  field :routing_number, String, null: true
  def routing_number
    if (defined?(current_admin) && current_admin.present?) ||
         current_user&.id == @object.creator_id
      @object.routing_number
    else
      nil
    end
  end

  field :bank_name, String, null: true
  field :bank_address, Types::AddressType, null: true
  field :address, Types::AddressType, null: true

  field :name_on_account, String, null: true
  field :plaid_verification_status, String, null: true
  field :usable, Boolean, null: true, method: :usable?

  field :plaid_institution_name, String, null: true
  def plaid_institution_name
    @object.plaid_institution_name || 'My Account'
  end
  field :logo_base64, String, null: true
  field :brand_color, String, null: true

  field :balances, Types::CounterpartyBalancesType, null: true
  def balances
    if (defined?(current_admin) && current_admin.present?) ||
         current_user&.id == @object.creator_id
      @object.balances
    else
      nil
    end
  end

  field :linked, Boolean, null: true
  field :link_offline, Boolean, null: true, method: :plaid_link_offline

  field :scope, String, null: true

  field :transferrable_type, String, null: true
  def transferrable_type
    'Counterparty'
  end
end
