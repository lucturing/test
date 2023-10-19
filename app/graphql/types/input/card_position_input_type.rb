module Types
  module Input
    class CardPositionInputType < Types::BaseInputObject
      argument :id, ID, required: true
      argument :position, Integer, required: true
    end
  end
end
