class Types::QuoteType < Types::BaseObject
  field :id, ID, null: true
  field :author, String, null: true
  field :title, String, null: true
end
