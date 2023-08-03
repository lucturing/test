module Types
  class CardIssueRecordType < BaseObject
    description 'A record of card issuance'

    field :id, ID, null: true
    field :card_id, ID, null: true
  end
end
