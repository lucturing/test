module Types
  class ErrorType < BaseObject
    description 'A user-readable error'

    field :message, String, null: true, description: 'A description of the error'
    field :path, [String], null: true, description: 'Which input value this error came from'
  end
end
