module Types
  class AccountTpDataType < BaseObject
    description 'The raw TP response data'
    field :id, ID, null: true
    field :tp_online, Boolean, null: true
    field :tp_data, String, null: true
  end
end
