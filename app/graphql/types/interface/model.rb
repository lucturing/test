module Types
  module Interface
    module Model
      include Types::Interface::Base
      description 'A model with a unique ID'
      field :id, ID, null: true
    end
  end
end
