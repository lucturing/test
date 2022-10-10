module Types
  module Enum
    class NoteSourceType < Base
      graphql_name 'NoteSourceType'
      description 'A type of object that can have a note attached to it'

      value Goal.name
      value Tran.name
      value Bill.name
      value Transfer.name
    end
  end
end
